:- module(api, [diagnosticar/2]).

:- use_module(texto/tokenizar).
:- use_module(motor/detector).
:- use_module(correccion/corrector).
:- use_module(conocimiento/errores).
:- use_module(conocimiento/ejercicios).

% diagnosticar(+Texto, -Resultado)
% Resultado = resultado(Diagnosticos, OracionCorregida)
% Diagnosticos = [diagnostico(Tipo, span(TokIni,TokFin,CharIni,CharFin),
%                             Desc, Regla, Correccion, Ejercicio)]
%   span/4 agrupa el intervalo de tokens (para editar) y el de caracteres
%   (para resaltar en la interfaz).
diagnosticar(Texto, resultado(Diagnosticos, Corregida)) :-
    detector:detectar(Texto, Crudos),
    detector:resolver_hallazgos(Crudos, Hallazgos),
    tokenizar:tokenizar_con_pos(Texto, Toks),
    findall(
        diagnostico(Tipo, span(TokIni, TokFin, CharIni, CharFin),
                    Desc, Regla, Correccion, Ejercicio),
        ( member(hallazgo(Tipo, TokIni, TokFin, _), Hallazgos),
          rango_chars(Toks, TokIni, TokFin, CharIni, CharFin),
          info_error(Tipo, Desc, Regla, Correccion, Ejercicio)
        ),
        Diagnosticos),
    (   Crudos == []
    ->  texto_normal(Texto, Corregida)
    ;   corrector:corregir_texto(Texto, Corregida)
    ).

% info_error(+Tipo, -Desc, -Regla, -Correccion, -Ejercicio)
% Si una regla no tiene entrada en el catálogo, se genera un diagnóstico
% genérico en lugar de hacer desaparecer el error silenciosamente.
info_error(Tipo, Desc, Regla, Correccion, Ejercicio) :-
    (   errores:error_info(Tipo, Desc0, Regla0, Correccion0, _)
    ->  Desc = Desc0, Regla = Regla0, Correccion = Correccion0
    ;   format(atom(Desc), 'Error de ~w detectado por el motor.', [Tipo]),
        Regla = 'Regla registrada en detector:regla/3.',
        Correccion = 'Consulta la documentación del tipo de error.'
    ),
    (   ejercicios:generar_ejercicio(Tipo, Ejercicio0)
    ->  Ejercicio = Ejercicio0
    ;   format(atom(Ejercicio), 'Corrige el error de tipo ~w.', [Tipo])
    ).

% rango_chars(+Toks, +TokIni, +TokFin, -CharIni, -CharFin)
% Ajusta índices fuera de rango para no perder el diagnóstico si una regla
% emite un span defectuoso. Si no hay tokens, devuelve un rango vacío.
rango_chars(Toks, TokIni, TokFin, CharIni, CharFin) :-
    length(Toks, N),
    (   N > 0
    ->  I0 is max(0, min(TokIni, N - 1)),
        I1 is max(I0, min(TokFin - 1, N - 1)),
        nth0(I0, Toks, tok(_, _, _, CharIni, _)),
        nth0(I1, Toks, tok(_, _, _, _, CharFin))
    ;   CharIni = 0,
        CharFin = 0
    ).

% Normaliza la entrada a string (para devolverla tal cual si no hay errores).
texto_normal(Texto, Texto) :- string(Texto), !.
texto_normal(Texto, Corregida) :-
    tokenizar:texto_a_atomo(Texto, A),
    atom_string(A, Corregida).
