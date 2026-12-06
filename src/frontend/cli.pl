:- module(cli, [run/0, demo/0]).

:- use_module('../backend/api.pl').

% run/0 - Punto de entrada CLI con menú.
run :-
    format('Sistema experto en errores del francés~n'),
    format('1. Probar con "je suis 25 ans"~n'),
    format('2. Introducir una oración~n'),
    format('Opción: '),
    read(Opcion),
    (   Opcion =:= 1 ->
        demo
    ;   Opcion =:= 2 ->
        format('Introduce una oración en francés: '),
        read_line_to_string(user_input, Oracion),
        api:diagnosticar(Oracion, Resultado),
        mostrar_resultado(Resultado)
    ;   format('Opción no válida~n')
    ).

% demo/0 - Ejemplo no interactivo.
demo :-
    api:diagnosticar('je suis 25 ans', Resultado),
    mostrar_resultado(Resultado).

% --- Presentación de resultados (I/O) ---
mostrar_resultado(resultado([], _Corregida)) :-
    format('No se detectaron errores de francés~n').

mostrar_resultado(resultado(Diagnosticos, Corregida)) :-
    Diagnosticos \== [],
    forall(
        member(diagnostico(Tipo, span(TokIni, TokFin, _, _),
                           Desc, Regla, Correccion, Ejercicio), Diagnosticos),
        ( format('Error detectado (~w) [tokens ~w-~w]:~n', [Tipo, TokIni, TokFin]),
          format('~a~n', [Desc]),
          format('Regla violada: ~a~n', [Regla]),
          format('Corrección: ~a~n', [Correccion]),
          format('Ejercicio: ~a~n~n', [Ejercicio])
        )),
    format('Oración corregida: ~a~n', [Corregida]).
