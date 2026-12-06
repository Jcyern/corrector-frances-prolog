:- module(api, [diagnosticar/2]).

:- use_module(detector).
:- use_module(errores).
:- use_module(corrector).
:- use_module(ejercicios).
:- use_module(tokenizar).

% diagnosticar(+Texto, -Resultado)
% Resultado = resultado(Diagnosticos, OracionCorregida)
% Diagnosticos = [diagnostico(Tipo, span(TokIni,TokFin,CharIni,CharFin),
%                             Desc, Regla, Correccion, Ejercicio)]
%   span/4 agrupa el intervalo de tokens (para editar) y el de caracteres
%   (para resaltar en la interfaz).
diagnosticar(Texto, resultado(Diagnosticos, Corregida)) :-
    detector:detectar(Texto, Hallazgos),
    tokenizar:tokenizar_con_pos(Texto, Toks),
    findall(
        diagnostico(Tipo, span(TokIni, TokFin, CharIni, CharFin),
                    Desc, Regla, Correccion, Ejercicio),
        ( member(hallazgo(Tipo, TokIni, TokFin, _), Hallazgos),
          rango_chars(Toks, TokIni, TokFin, CharIni, CharFin),
          errores:error_info(Tipo, Desc, Regla, Correccion, _),
          ejercicios:generar_ejercicio(Tipo, Ejercicio)
        ),
        Diagnosticos),
    (   Hallazgos == []
    ->  texto_normal(Texto, Corregida)
    ;   corrector:corregir_texto(Texto, Corregida)
    ).

% rango_chars(+Toks, +TokIni, +TokFin, -CharIni, -CharFin)
rango_chars(Toks, TokIni, TokFin, CharIni, CharFin) :-
    nth0(TokIni, Toks, tok(_, _, _, CharIni, _)),
    Fin1 is TokFin - 1,
    nth0(Fin1, Toks, tok(_, _, _, _, CharFin)).

% Normaliza la entrada a string (para devolverla tal cual si no hay errores).
texto_normal(Texto, Texto) :- string(Texto), !.
texto_normal(Texto, Corregida) :-
    tokenizar:texto_a_atomo(Texto, A),
    atom_string(A, Corregida).
