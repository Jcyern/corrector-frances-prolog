:- module(detector, [detectar/2]).
:- use_module('src/tokenizar.pl').
:- use_module('src/errores.pl').

detectar(Texto, Errores) :-
    tokenizar(Texto, Tokens),
    findall(error(edad, Pos, Edad), error_edad(Tokens, Pos, Edad), Errores).

error_edad(Tokens, Pos, Edad) :-
    append(Antes, [je,suis,E,ans|_], Tokens),
    atom_number(E, Edad),
    length(Antes, Pos).
