:- use_module(library(plunit)).

:- use_module('../src/backend/tokenizar.pl').
:- use_module('../src/backend/detector.pl').
:- use_module('../src/backend/corrector.pl').
:- use_module('../src/backend/ejercicios.pl').
:- use_module('../src/backend/api.pl').

:- begin_tests(tokenizar).

test(texto_a_atomo_numero) :-
    tokenizar:texto_a_atomo(25, '25').

test(texto_a_atomo_flotante) :-
    tokenizar:texto_a_atomo(3.5, '3.5').

test(texto_a_atomo_string) :-
    tokenizar:texto_a_atomo("hola", hola).

test(texto_a_atomo_atomo) :-
    tokenizar:texto_a_atomo(hola, hola).

test(atom_number_parsea) :-
    atom_number('25', 25).

test(atom_number_rechaza_texto) :-
    \+ atom_number(hola, _).

test(tokenizar_oracion) :-
    tokenizar:tokenizar("Je suis 25 ans.", [je,suis,'25',ans]).

test(tokenizar_apostrofo) :-
    tokenizar:tokenizar('J\'ai 25 ans', [j,ai,'25',ans]).

test(tokenizar_vacia) :-
    tokenizar:tokenizar("", []).

test(tokenizar_solo_puntuacion) :-
    tokenizar:tokenizar("...!", []).

test(tokenizar_numero_suelto) :-
    tokenizar:tokenizar(25, ['25']).

:- end_tests(tokenizar).

:- begin_tests(detector).

test(detecta_edad) :-
    detector:detectar('je suis 25 ans', [error(edad, 0, 25, _)]).

test(detecta_edad_con_contexto) :-
    detector:detectar('bonjour je suis 30 ans', [error(edad, 1, 30, _)]).

test(sin_errores) :-
    detector:detectar('j\'ai 25 ans', []).

:- end_tests(detector).

:- begin_tests(corrector).

test(corrige_edad) :-
    corrector:corregir(edad, 'je suis 25 ans', Corregida),
    Corregida == "j'ai 25 ans".

:- end_tests(corrector).

:- begin_tests(ejercicios).

test(ejercicio_edad) :-
    ejercicios:generar_ejercicio(edad, E),
    E == 'Completa: J\'___ ~w ans'.

:- end_tests(ejercicios).

:- begin_tests(api).

test(diagnostico_completo) :-
    api:diagnosticar('je suis 25 ans', Resultado),
    Resultado = [diagnostico(edad, 0, _Desc, _Regla, Corregida, _Ejercicio)],
    Corregida == "j'ai 25 ans".

test(diagnostico_sin_errores) :-
    api:diagnosticar('j\'ai 25 ans', []).

:- end_tests(api).
