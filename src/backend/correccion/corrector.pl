:- module(corrector,
          [ corregir_texto/2,
            aplicar_ediciones/3
          ]).

:- use_module('../texto/tokenizar').
:- use_module('../motor/detector').
:- use_module('../motor/reglas/elision').

% corregir_texto(+Texto, -Corregida)
% Detecta todos los errores y aplica sus ediciones en dos fases:
%   1. reglas gramaticales/léxicas (todo menos elisión), reanalizando hasta que
%      no queden hallazgos o se agote el presupuesto de iteraciones;
%   2. elisión sobre el texto ya corregido y re-tokenizado.
%
% La elisión fusiona dos tokens en uno ("je est" -> "j'est"), así que aplicarla
% en la misma pasada tapa la corrección del verbo ("est" -> "suis") o de la edad
% ("je a 25 ans" -> "j'a 25 ans"). Resolviéndola al final, esas correcciones se
% aplican primero y la elisión se recalcula sobre el resultado. El reanálisis de
% la fase 1 resuelve además errores encadenados ("tu est 25 ans" -> "tu as 25 ans").
% Las mayúsculas, puntuación y espacios ajenos al error se conservan.
corregir_texto(Texto, Corregida) :-
    corregir_gramatica(Texto, 5, Intermedia),
    aplicar_elision_final(Intermedia, Corregida).

% corregir_gramatica(+Texto, +Iteraciones, -Corregida)
% Aplica las reglas no-elisión y vuelve a analizar el resultado: una corrección
% puede destapar otra ("tu est 25 ans": primero concordancia, luego edad). El
% límite de iteraciones garantiza la terminación aunque una regla no converja.
corregir_gramatica(Texto, N, Final) :-
    detector:detectar(Texto, Hallazgos),
    separar_elision(Hallazgos, Otros),
    tokenizar:tokenizar_con_pos(Texto, Toks),
    (   Otros == []
    ->  Final = Texto
    ;   N =< 0
    ->  Final = Texto
    ;   aplicar_ediciones_texto(Texto, Toks, Otros, Siguiente),
        N1 is N - 1,
        corregir_gramatica(Siguiente, N1, Final)
    ).

% aplicar_elision_final(+Texto, -Corregida)
% Recalcula la elisión sobre el texto intermedio: los spans de la primera
% pasada dejan de ser válidos en cuanto cambia la longitud de un token.
aplicar_elision_final(Texto, Corregida) :-
    tokenizar:tokenizar_con_pos(Texto, Toks),
    elision:detectar_elision_tokens(Toks, Hallazgos),
    aplicar_ediciones_texto(Texto, Toks, Hallazgos, Corregida).

% separar_elision(+Hallazgos, -Otros)
% Conserva el orden de los hallazgos y descarta los de tipo elision.
separar_elision([], []).
separar_elision([hallazgo(elision, _, _, _)|Hs], Otros) :-
    !,
    separar_elision(Hs, Otros).
separar_elision([H|Hs], [H|Otros]) :-
    separar_elision(Hs, Otros).

% aplicar_ediciones_texto(+Texto, +Toks, +Hallazgos, -Corregida)
% Reconstruye la oración empalmando los caracteres originales con los
% reemplazos de cada hallazgo. Los spans inválidos se ignoran para que una
% regla defectuosa no tumbe toda la corrección.
aplicar_ediciones_texto(Texto, Toks, Hallazgos, Corregida) :-
    sort_hallazgos(Hallazgos, Ordenados0),
    sin_solape(Ordenados0, Ordenados),
    tokenizar:texto_a_atomo(Texto, Atom),
    atom_string(Atom, Original),
    string_chars(Original, Chars),
    editar_chars(Chars, 0, Toks, Ordenados, Resultado),
    string_chars(Corregida, Resultado).

editar_chars(Chars, _, _, [], Chars) :- !.
editar_chars(Chars, Pos, Toks, [hallazgo(_, D, H, Rep)|Resto], Out) :-
    (   span_valido(D, H, Toks),
        nth0(D, Toks, tok(_, _, _, CI0, _)),
        FinTok is H - 1,
        nth0(FinTok, Toks, tok(_, _, _, _, CF)),
        CI0 >= Pos
    ->  CI = CI0,
        LargoAntes is CI - Pos,
        tomar(Chars, LargoAntes, Antes, TrasIni),
        LargoErr is CF - CI,
        tomar(TrasIni, LargoErr, Err, TrasErr),
        reemplazo_chars(Rep, Err, RepChars),
        append(Antes, RepChars, Out1),
        editar_chars(TrasErr, CF, Toks, Resto, Out2),
        append(Out1, Out2, Out)
    ;   % Span fuera de rango o solapado: se omite esa edición.
        editar_chars(Chars, Pos, Toks, Resto, Out)
    ).

tomar(Lista, N, Tomados, Resto) :-
    length(Tomados, N),
    append(Tomados, Resto, Lista).

% Construye el texto de reemplazo. Si el tramo original empezaba en mayúscula
% ("Je"), el reemplazo también ("J'ai").
reemplazo_chars(Rep, Err, RepChars) :-
    atomic_list_concat(Rep, ' ', Atom),
    atom_chars(Atom, Chars0),
    (   Err = [C0|_],
        char_type(C0, upper),
        Chars0 = [R0|Rs]
    ->  upcase_atom(R0, RU),
        RepChars = [RU|Rs]
    ;   RepChars = Chars0
    ).

span_valido(D, H, Lista) :-
    integer(D), integer(H),
    D >= 0, H > D,
    length(Lista, N),
    H =< N.

% aplicar_ediciones(+Palabras, +Hallazgos, -Resultado)
% Los hallazgos usan índices de token; se aplican de izquierda a derecha
% manteniendo un offset para que los índices sigan siendo válidos.
aplicar_ediciones(Palabras, Hallazgos, Resultado) :-
    sort_hallazgos(Hallazgos, Ordenados0),
    sin_solape(Ordenados0, Ordenados),
    aplicar(Palabras, 0, Ordenados, Resultado).

aplicar(Palabras, _, [], Palabras) :- !.
aplicar(Palabras, Off, [hallazgo(_, D, H, Rep)|Resto], Resultado) :-
    (   integer(D), integer(H),
        D2 is D + Off,
        H2 is H + Off,
        span_valido(D2, H2, Palabras)
    ->  reemplazar(Palabras, D2, H2, Rep, Palabras2),
        Largo is H - D,
        length(Rep, LR),
        Off2 is Off + (LR - Largo),
        aplicar(Palabras2, Off2, Resto, Resultado)
    ;   aplicar(Palabras, Off, Resto, Resultado)
    ).

% reemplazar(+Lista, +Desde, +Hasta, +Reemplazo, -Nuevo)
reemplazar(Lista, D, H, Rep, Nuevo) :-
    length(Antes, D),
    append(Antes, Resto, Lista),
    N is H - D,
    length(Elim, N),
    append(Elim, Despues, Resto),
    append(Antes, Rep, T1),
    append(T1, Despues, Nuevo),
    !.

% Ordena los hallazgos por su posición de inicio (Desde).
sort_hallazgos(Hs, Ordenados) :-
    maplist(hallazgo_par, Hs, Pares),
    msort(Pares, ParesOrdenados),
    maplist(par_hallazgo, ParesOrdenados, Ordenados).

hallazgo_par(hallazgo(T, D, H, R), D-hallazgo(T, D, H, R)).
par_hallazgo(_-H, H).

% sin_solape(+Ordenados, -SinSolape)
% Conserva el primer hallazgo de cada tramo y descarta los que se solapan
% (incluidos duplicados). Los tramos adyacentes (Desde =:= FinPrevio) se
% conservan. Evita offsets negativos al aplicar ediciones.
sin_solape([], []).
sin_solape([hallazgo(T, D, H, R)|Hs], Out) :-
    sin_solape_desde(H, Hs, Resto),
    Out = [hallazgo(T, D, H, R)|Resto].

sin_solape_desde(_, [], []) :- !.
sin_solape_desde(FinPrevio, [hallazgo(T, D, H, R)|Hs], Out) :-
    (   D < FinPrevio
    ->  Fin1 is max(FinPrevio, H),
        sin_solape_desde(Fin1, Hs, Out)
    ;   sin_solape_desde(H, Hs, Resto),
        Out = [hallazgo(T, D, H, R)|Resto]
    ).
