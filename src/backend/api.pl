:- module(api, [diagnosticar/2]).

:- use_module(detector).
:- use_module(errores).
:- use_module(corrector).
:- use_module(ejercicios).

% diagnosticar(+Texto, -Resultado)
% Orquestador puro (sin I/O): detectar -> explicar -> corregir -> ejercicio.
% Resultado = [diagnostico(Tipo, Pos, Descripcion, Regla, Correccion, Ejercicio)]
diagnosticar(Texto, Resultado) :-
    detector:detectar(Texto, Errores),
    findall(
        diagnostico(Tipo, Pos, Desc, Regla, Corregida, Ejercicio),
        ( member(error(Tipo, Pos, _, _), Errores),
          errores:error_info(Tipo, Desc, Regla, _, _Plantilla),
          corregir_segun(Tipo, Texto, Corregida),
          ejercicios:generar_ejercicio(Tipo, Ejercicio)
        ),
        Resultado).

% Punto de extensión: una cláusula por tipo de error corregible.
corregir_segun(Tipo, Texto, Corregida) :-
    corrector:corregir(Tipo, Texto, Corregida).
