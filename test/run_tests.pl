:- use_module(library(plunit)).
:- [src/main].
:- use_module('src/tokenizar.pl').

:- begin_tests(main_tests).

test(sumar_dos_tres_es_cinco) :-
    sumar(2, 3, 5).

test(es_par_cuatro) :-
    es_par(4).

test(es_impar_cinco) :-
    \+ es_par(5).

:- end_tests(main_tests).

:- begin_tests(tokenizar_tests).

test(texto_a_atomo_numero) :-
    texto_a_atomo(25, '25').

test(texto_a_atomo_flotante) :-
    texto_a_atomo(3.5, '3.5').

test(texto_a_atomo_string) :-
    texto_a_atomo("hola", hola).

test(texto_a_atomo_atomo) :-
    texto_a_atomo(hola, hola).

test(atom_number_parsea) :-
    atom_number('25', 25).

test(atom_number_rechaza_texto) :-
    \+ atom_number(hola, _).

test(tokenizar_oracion) :-
    tokenizar("Je suis 25 ans.", [je,suis,'25',ans]).

test(tokenizar_apostrofo) :-
    tokenizar('J\'ai 25 ans', [j,ai,'25',ans]).

test(tokenizar_vacia) :-
    tokenizar("", []).

test(tokenizar_solo_puntuacion) :-
    tokenizar("...!", []).

test(tokenizar_numero_suelto) :-
    tokenizar(25, ['25']).

:- end_tests(tokenizar_tests).
