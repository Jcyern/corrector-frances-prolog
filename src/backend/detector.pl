:- module(detector, [detectar/2]).

:- use_module(tokenizar).
:- use_module(errores).
:- use_module(elision).

% detectar(+Texto, -Errores)
% Errores = [error(Tipo, Pos, Dato, Descripcion)]
detectar(Texto, Errores) :-
    tokenizar:tokenizar(Texto, Tokens),
    findall(
        error(edad, Pos, Edad, Descripcion),
        error_edad(Tokens, Pos, Edad, Descripcion),
        ErroresEdad),
    elision:detectar_elision(Texto, ErroresElision),
    append(ErroresEdad, ErroresElision, Errores).

error_edad(Tokens, Pos, Edad, Descripcion) :-
    append(Antes, [je,suis,E|_Despues], Tokens),
    atom_number(E, Edad),
    length(Antes, Pos),
    errores:error_info(edad, Descripcion, _, _, _).
