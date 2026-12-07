:- module(cli, [run/0, demo/0, opcion_de_linea/2]).

:- use_module('../backend/api.pl').
:- use_module('../backend/conocimiento/errores.pl').

% run/0 - Punto de entrada CLI con menú.
run :-
    format('Sistema experto en errores del francés~n'),
    format('1. Probar con "je suis 25 ans"~n'),
    format('2. Introducir una oración~n'),
    format('3. Ver errores detectables~n'),
    format('Opción: '),
    read_line_to_string(user_input, Linea0),
    (   Linea0 == end_of_file
    ->  format('Entrada cancelada~n')
    ;   (   opcion_de_linea(Linea0, Opcion)
        ->  ejecutar_opcion(Opcion)
        ;   format('Opción no válida~n')
        )
    ).

opcion_de_linea(Linea0, Opcion) :-
    normalize_space(string(Linea), Linea0),
    atom_string(Atom, Linea),
    atom_number(Atom, Opcion).

ejecutar_opcion(1) :-
    demo.
ejecutar_opcion(2) :-
    format('Introduce una oración en francés: '),
    read_line_to_string(user_input, Oracion),
    (   Oracion == end_of_file
    ->  format('Entrada cancelada~n')
    ;   api:diagnosticar(Oracion, Resultado),
        mostrar_resultado(Resultado)
    ).
ejecutar_opcion(3) :-
    mostrar_catalogo.
ejecutar_opcion(_) :-
    format('Opción no válida~n').

% demo/0 - Ejemplo no interactivo.
demo :-
    api:diagnosticar('je suis 25 ans', Resultado),
    mostrar_resultado(Resultado).

% mostrar_catalogo/0 - Documento de los errores que reconoce el motor.
mostrar_catalogo :-
    format('Errores que detecta el sistema:~n~n'),
    forall(
        errores:error_info(Tipo, _Desc, Regla, _Correccion, _Ejercicio),
        ( errores:error_titulo(Tipo, Titulo),
          errores:error_descripcion(Tipo, Desc),
          errores:error_ejemplo(Tipo, Mal, Bien),
          format('~w~n', [Titulo]),
          format('  ~w~n', [Desc]),
          format('  Ejemplo: ~w -> ~w~n', [Mal, Bien]),
          format('  Regla: ~w~n~n', [Regla])
        )).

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
