:- module(corrector,
          [ corregir_texto/2,
            aplicar_ediciones/3
          ]).

:- use_module(tokenizar).
:- use_module(detector).

% corregir_texto(+Texto, -Corregida)
% Detecta todos los errores y aplica sus ediciones sobre los tokens,
% componiéndolas en una sola oración corregida.
corregir_texto(Texto, Corregida) :-
    detector:detectar(Texto, Hallazgos),
    tokenizar:tokenizar_con_pos(Texto, Toks),
    tokenizar:palabras_de_tokens(Toks, Palabras),
    aplicar_ediciones(Palabras, Hallazgos, Resultado),
    atomic_list_concat(Resultado, ' ', Atom),
    atom_string(Atom, Corregida).

% aplicar_ediciones(+Palabras, +Hallazgos, -Resultado)
% Los hallazgos usan índices de token; se aplican de izquierda a derecha
% manteniendo un offset para que los índices sigan siendo válidos.
aplicar_ediciones(Palabras, Hallazgos, Resultado) :-
    sort_hallazgos(Hallazgos, Ordenados0),
    sin_solape(Ordenados0, Ordenados),
    aplicar(Palabras, 0, Ordenados, Resultado).

aplicar(Palabras, _, [], Palabras) :- !.
aplicar(Palabras, Off, [hallazgo(_, D, H, Rep)|Resto], Resultado) :-
    D2 is D + Off,
    H2 is H + Off,
    reemplazar(Palabras, D2, H2, Rep, Palabras2),
    Largo is H - D,
    length(Rep, LR),
    Off2 is Off + (LR - Largo),
    aplicar(Palabras2, Off2, Resto, Resultado).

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
