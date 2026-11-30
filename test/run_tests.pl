:- use_module(library(plunit)).

:- use_module('../src/backend/tokenizar.pl').
:- use_module('../src/backend/detector.pl').
:- use_module('../src/backend/corrector.pl').
:- use_module('../src/backend/ejercicios.pl').
:- use_module('../src/backend/api.pl').
:- use_module('../src/backend/elision.pl').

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
    tokenizar:tokenizar('J\'ai 25 ans', ['j\'ai','25',ans]).

test(tokenizar_vacia) :-
    tokenizar:tokenizar("", []).

test(tokenizar_solo_puntuacion) :-
    tokenizar:tokenizar("...!", []).

test(tokenizar_numero_suelto) :-
    tokenizar:tokenizar(25, ['25']).

test(tokenizar_salto_linea) :-
    tokenizar:tokenizar('Je suis 30\n ans', [je,suis,'30',ans]).

test(tokenizar_tabulador) :-
    tokenizar:tokenizar('Je suis\t30 ans', [je,suis,'30',ans]).

:- end_tests(tokenizar).

:- begin_tests(detector).

test(detecta_edad) :-
    detector:detectar('je suis 25 ans', [error(edad, 0, 25, _)]).

test(detecta_edad_con_contexto) :-
    detector:detectar('bonjour je suis 30 ans', [error(edad, 1, 30, _)]).

test(sin_errores) :-
    detector:detectar('j\'ai 25 ans', []).

test(detecta_edad_con_salto_linea) :-
    detector:detectar('Je suis 30\n ans', [error(edad, 0, 30, _)]).

test(detecta_edad_y_elision) :-
    detector:detectar('Je suis 30\n ans. Je me appelle JC', Errores),
    memberchk(error(edad, 0, 30, _), Errores),
    memberchk(error(elision, 5, me, _), Errores).

:- end_tests(detector).

:- begin_tests(elision).

test(detecta_me_appelle) :-
    elision:detectar_elision('je me appelle', [error(elision, 1, me, _)]).

test(detecta_apostrofo_faltante) :-
    elision:detectar_elision('m appelle', [error(elision, 0, m, _)]).

test(detecta_le_enfant) :-
    elision:detectar_elision('le enfant', [error(elision, 0, le, _)]).

test(detecta_si_il) :-
    elision:detectar_elision('si il vient', [error(elision, 0, si, _)]).

test(corrige_me_appelle) :-
    elision:corregir_elision('je me appelle', Corregida),
    Corregida == "je m'appelle".

test(corrige_apostrofo_faltante) :-
    elision:corregir_elision('m appelle', Corregida),
    Corregida == "m'appelle".

test(corrige_le_enfant) :-
    elision:corregir_elision('le enfant', Corregida),
    Corregida == "l'enfant".

test(corrige_si_il) :-
    elision:corregir_elision('si il vient', Corregida),
    Corregida == "s'il vient".

test(sin_falsos_positivos) :-
    elision:detectar_elision('j\'ai 25 ans', []),
    elision:detectar_elision('il a 25 ans', []),
    elision:detectar_elision('je m\'appelle', []),
    elision:detectar_elision('si elle vient', []).

:- end_tests(elision).

:- begin_tests(corrector).

test(corrige_edad) :-
    corrector:corregir(edad, 'je suis 25 ans', Corregida),
    Corregida == "j'ai 25 ans".

test(corrige_elision) :-
    corrector:corregir(elision, 'je me appelle', Corregida),
    Corregida == "je m'appelle".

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
