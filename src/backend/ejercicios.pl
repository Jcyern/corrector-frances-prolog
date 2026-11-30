:- module(ejercicios, [generar_ejercicio/2]).

:- use_module(errores).

% generar_ejercicio(+Tipo, -Ejercicio)
% Devuelve la plantilla de ejercicio asociada al tipo de error.
% La plantilla viene del catálogo error_info/5.
generar_ejercicio(Tipo, Ejercicio) :-
    errores:error_info(Tipo, _, _, _, Ejercicio).

% Ejemplo de uso
% ?- generar_ejercicio(edad, E).
% E = 'Completa: J\'___ ~w ans'.
