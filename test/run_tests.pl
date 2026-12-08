:- use_module(library(plunit)).

:- use_module('../src/backend/texto/tokenizar.pl').
:- use_module('../src/backend/motor/detector.pl').
:- use_module('../src/backend/correccion/corrector.pl').
:- use_module('../src/backend/conocimiento/ejercicios.pl').
:- use_module('../src/backend/conocimiento/conjugaciones.pl').
:- use_module('../src/backend/conocimiento/lexico.pl').
:- use_module('../src/backend/conocimiento/errores.pl').
:- use_module('../src/backend/conocimiento/pruebas.pl').
:- use_module('../src/backend/api.pl').
:- use_module('../src/backend/motor/reglas/elision.pl').
:- use_module('../src/frontend/web.pl').
:- use_module('../src/frontend/cli.pl').

% Fase B: gramatica.pl todavía no existe. El catch solo silencia el
% "archivo no encontrado"; en cuanto se cree el módulo, se carga solo.
:- catch(use_module('../src/backend/gramatica/gramatica.pl'),
         error(existence_error(source_sink, _), _),
         true).
:- use_module('../src/backend/gramatica/ast_gram.pl').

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

test(tokenizar_con_pos) :-
    tokenizar:tokenizar_con_pos('Je suis 25 ans', T),
    T == [ tok(je,   0, 1,  0,  2),
           tok(suis, 1, 2,  3,  7),
           tok('25', 2, 3,  8, 10),
           tok(ans,  3, 4, 11, 14) ].

test(tokenizar_con_pos_palabras) :-
    tokenizar:tokenizar_con_pos('Je me appelle', T),
    tokenizar:palabras_de_tokens(T, [je,me,appelle]).

test(tokenizar_decimal) :-
    tokenizar:tokenizar('je suis 3.5 ans', [je,suis,'3.5',ans]).

test(tokenizar_comillas_tipograficas) :-
    tokenizar:tokenizar('“Je suis 25 ans”', [je,suis,'25',ans]).

test(tokenizar_apostrofo_tipografico) :-
    tokenizar:tokenizar('j’ai 25 ans', ['j\'ai','25',ans]).

test(tokenizar_nbsp) :-
    tokenizar:tokenizar("je\u00A0suis 25 ans", [je,suis,'25',ans]).

:- end_tests(tokenizar).

:- begin_tests(conjugaciones).

test(venir_subjuntivo) :-
    conj(venir, presente, subjuntivo, sg, 2, viennes).

test(venir_indicativo) :-
    conj(venir, presente, indicativo, sg, 2, viens).

test(lema_de_viens) :-
    once(lema_de(viens, venir)).

test(avoir_subjuntivo_1sg) :-
    conj(avoir, presente, subjuntivo, sg, 1, aie).

test(etre_subjuntivo_3pl) :-
    conj(etre, presente, subjuntivo, pl, 3, soient).

test(parler_vous_subjuntivo) :-
    conj(parler, presente, subjuntivo, pl, 2, parliez).

test(falloir_faut) :-
    conj(falloir, presente, indicativo, sg, 3, faut).

% En los verbos -er, 1sg/2sg/3sg/3pl coinciden entre indicativo y subjuntivo.
test(parler_formas_coinciden, [nondet]) :-
    conj(parler, presente, indicativo, sg, 1, parle),
    conj(parler, presente, subjuntivo, sg, 1, parle).

test(no_forma_inventada, [fail]) :-
    conj(venir, presente, subjuntivo, sg, 2, viens).

:- end_tests(conjugaciones).

:- begin_tests(detector).

test(detecta_edad) :-
    detector:detectar('je suis 25 ans', [hallazgo(edad, 0, 2, _)]).

test(detecta_edad_con_contexto) :-
    detector:detectar('bonjour je suis 30 ans', [hallazgo(edad, 1, 3, _)]).

test(sin_errores) :-
    detector:detectar('j\'ai 25 ans', []).

test(detecta_edad_con_salto_linea) :-
    detector:detectar('Je suis 30\n ans', [hallazgo(edad, 0, 2, _)]).

test(detecta_edad_y_elision) :-
    detector:detectar('Je suis 30\n ans. Je me appelle JC', Errores),
    memberchk(hallazgo(edad, 0, 2, _), Errores),
    memberchk(hallazgo(elision, 5, 7, _), Errores).

% La edad debe ir seguida de "ans": no cualquier número.
test(no_detecta_edad_sin_ans) :-
    detector:detectar('je suis 25 pommes', []).

test(no_detecta_edad_suelta) :-
    detector:detectar('je suis 25', []).

test(no_detecta_edad_decimal) :-
    detector:detectar('je suis 3.5 ans', []).

test(detecta_edad_con_punto_final) :-
    detector:detectar('je suis 25 ans…', [hallazgo(edad, 0, 2, _)]).

% La regla cubre todas las personas con pronombre sujeto.
test(detecta_edad_todas_las_personas) :-
    forall(
        member(Oracion, [ 'je suis 25 ans',
                          'tu es 25 ans',
                          'il est 25 ans',
                          'elle est 25 ans',
                          'on est 25 ans',
                          'nous sommes 25 ans',
                          'vous êtes 25 ans',
                          'ils sont 25 ans',
                          'elles sont 25 ans' ]),
        detector:detectar(Oracion, [hallazgo(edad, 0, 2, _)])).

test(reemplazo_edad_por_persona) :-
    findall(Rep,
        ( member(Oracion, [ 'tu es 25 ans',
                            'il est 25 ans',
                            'nous sommes 25 ans',
                            'vous êtes 25 ans',
                            'ils sont 25 ans' ]),
          detector:detectar(Oracion, [hallazgo(edad, _, _, Rep)])
        ),
        Reemplazos),
    Reemplazos == [ [tu,as],
                    [il,a],
                    [nous,avons],
                    [vous,avez],
                    [ils,ont] ].

test(reemplazo_edad_je_elide) :-
    detector:detectar('je suis 25 ans', [hallazgo(edad, 0, 2, ['j\'ai'])]).

% Con el verbo correcto (avoir) no hay error de edad.
test(no_detecta_edad_con_avoir) :-
    detector:detectar('tu as 25 ans', []),
    detector:detectar('il a 25 ans', []),
    detector:detectar('nous avons 25 ans', []).

% Sin pronombre del léxico no se arriesga una corrección.
test(no_detecta_edad_con_sujeto_no_pronombre) :-
    detector:detectar('Jean est 25 ans', []).

:- end_tests(detector).

:- begin_tests(elision).

test(detecta_me_appelle) :-
    elision:detectar_elision('je me appelle', [hallazgo(elision, 1, 3, _)]).

test(detecta_apostrofo_faltante) :-
    elision:detectar_elision('m appelle', [hallazgo(elision, 0, 2, _)]).

test(detecta_le_enfant) :-
    elision:detectar_elision('le enfant', [hallazgo(elision, 0, 2, _)]).

test(detecta_si_il) :-
    elision:detectar_elision('si il vient', [hallazgo(elision, 0, 2, _)]).

test(detecta_puisque_il) :-
    elision:detectar_elision('puisque il vient', Hs),
    Hs = [hallazgo(elision, 0, 2, [Nuevo])],
    Nuevo == 'puisqu\'il'.

test(detecta_jusque_il) :-
    elision:detectar_elision('jusque il vient', Hs),
    Hs = [hallazgo(elision, 0, 2, [Nuevo])],
    Nuevo == 'jusqu\'il'.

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

test(corrige_h_muda_con_apostrofo) :-
    elision:corregir_elision('l homme', Corregida),
    Corregida == "l'homme".

test(corrige_h_muda) :-
    elision:corregir_elision('le homme', Corregida),
    Corregida == "l'homme".

test(corrige_h_muda_acentuada) :-
    elision:corregir_elision('le hôpital', Corregida),
    Corregida == "l'hôpital".

test(no_elide_h_aspirada) :-
    elision:detectar_elision('le hibou', []),
    elision:detectar_elision('le héros', []),
    elision:detectar_elision('le hasard', []).

test(no_elide_y_consonantica) :-
    elision:detectar_elision('le yacht', []),
    elision:detectar_elision('la yole', []),
    elision:detectar_elision('le yoga', []).

test(elide_y_vocalica) :-
    elision:corregir_elision('d y aller', Corregida),
    Corregida == "d'y aller".

:- end_tests(elision).

:- begin_tests(corrector).

test(corrige_edad) :-
    corrector:corregir_texto('je suis 25 ans', Corregida),
    Corregida == "j'ai 25 ans".

test(corrige_elision) :-
    corrector:corregir_texto('je me appelle', Corregida),
    Corregida == "je m'appelle".

test(conserva_contexto) :-
    corrector:corregir_texto('bonjour je suis 25 ans', Corregida),
    Corregida == "bonjour j'ai 25 ans".

test(compone_ediciones) :-
    corrector:corregir_texto('je me appelle et je suis 25 ans', Corregida),
    Corregida == "je m'appelle et j'ai 25 ans".

test(corrige_puisque_il) :-
    corrector:corregir_texto('puisque il vient', Corregida),
    Corregida == "puisqu'il vient".

test(corrige_jusque_il) :-
    corrector:corregir_texto('jusque il vient', Corregida),
    Corregida == "jusqu'il vient".

test(corrige_edad_tu) :-
    corrector:corregir_texto('tu es 25 ans', Corregida),
    Corregida == "tu as 25 ans".

test(corrige_edad_tercera_persona) :-
    corrector:corregir_texto('il est 25 ans', Corregida),
    Corregida == "il a 25 ans".

test(corrige_edad_plural) :-
    corrector:corregir_texto('nous sommes 25 ans', Corregida),
    Corregida == "nous avons 25 ans".

test(corrige_edad_vous_mayuscula) :-
    corrector:corregir_texto('Vous êtes 30 ans.', Corregida),
    Corregida == "Vous avez 30 ans.".

test(corrige_edad_varias_personas) :-
    corrector:corregir_texto('je suis 25 ans et tu es 30 ans', Corregida),
    Corregida == "j'ai 25 ans et tu as 30 ans".

% Conserva mayúsculas y puntuación ajenas al error.
test(conserva_mayuscula_y_punto) :-
    corrector:corregir_texto('Je suis 25 ans.', Corregida),
    Corregida == "J'ai 25 ans.".

test(conserva_puntuacion_elision) :-
    corrector:corregir_texto('Je me appelle !', Corregida),
    Corregida == "Je m'appelle !".

test(conserva_interrogacion) :-
    corrector:corregir_texto('Pourquoi je suis 25 ans ?', Corregida),
    Corregida == "Pourquoi j'ai 25 ans ?".

% Un span inválido se ignora en vez de tumbar la corrección.
test(span_invalido_no_falla) :-
    corrector:aplicar_ediciones([bonjour], [hallazgo(edad, 99, 100, [x])], R),
    R == [bonjour].

test(span_invertido_no_falla) :-
    corrector:aplicar_ediciones([bonjour], [hallazgo(edad, 1, 0, [x])], R),
    R == [bonjour].

:- end_tests(corrector).

:- begin_tests(ejercicios).

test(ejercicio_edad) :-
    ejercicios:generar_ejercicio(edad, E),
    E == 'Completa: J\'___ ans'.

:- end_tests(ejercicios).

:- begin_tests(api).

test(diagnostico_completo) :-
    api:diagnosticar('je suis 25 ans',
        resultado([diagnostico(edad, span(0, 2, _, _),
                               _Desc, _Regla, _Correccion, _Ejercicio)],
                  Corregida)),
    Corregida == "j'ai 25 ans".

test(diagnostico_sin_errores) :-
    api:diagnosticar('j\'ai 25 ans', resultado([], _)).

test(api_conserva_contexto) :-
    api:diagnosticar('bonjour je suis 25 ans', resultado(_, Corregida)),
    Corregida == "bonjour j'ai 25 ans".

test(api_compone_ediciones) :-
    api:diagnosticar('je me appelle et je suis 25 ans', resultado(Diagnosticos, Corregida)),
    length(Diagnosticos, 2),
    Corregida == "je m'appelle et j'ai 25 ans".

test(api_edad_tercera_persona) :-
    api:diagnosticar('il est 25 ans',
        resultado([diagnostico(edad, span(0, 2, _, _), _, _, _, _)], Corregida)),
    Corregida == "il a 25 ans".

test(api_ordena_por_posicion) :-
    api:diagnosticar('je me appelle et je suis 25 ans', resultado(Diagnosticos, _)),
    Diagnosticos = [ diagnostico(elision, span(1, 3, _, _), _, _, _, _),
                     diagnostico(edad,    span(4, 6, _, _), _, _, _, _) ].

% La elisión no debe reportarse cuando su tramo lo explica otra regla: el
% auxiliar de "a allé" es el error raíz y la elisión depende de él.
test(api_elision_cede_ante_passe_compose) :-
    api:diagnosticar('je a allé',
        resultado([diagnostico(passe_compose, span(1, 2, _, _), _, _, _, _)], C)),
    C == "je suis allé".

test(api_elision_cede_ante_concordancia) :-
    api:diagnosticar('je est',
        resultado([diagnostico(concordancia_sv, span(1, 2, _, _), _, _, _, _)], C)),
    C == "je suis".

% Sin conflicto, la elisión se sigue reportando.
test(api_elision_sin_conflicto) :-
    api:diagnosticar('je me appelle',
        resultado([diagnostico(elision, span(1, 3, _, _), _, _, _, _)], C)),
    C == "je m'appelle".

:- end_tests(api).

:- begin_tests(conflictos).

test(prioridad_alta_gana) :-
    detector:resolver_hallazgos(
        [hallazgo(elision, 0, 2, [x]),
         hallazgo(passe_compose, 1, 2, [y])],
        R),
    R == [hallazgo(passe_compose, 1, 2, [y])].

% Los tramos adyacentes no solapan: "elle a allé" conserva auxiliar y participio.
test(adyacentes_no_solapan) :-
    detector:resolver_hallazgos(
        [hallazgo(passe_compose, 1, 2, [a]),
         hallazgo(passe_compose, 2, 3, [b])],
        R),
    R == [hallazgo(passe_compose, 1, 2, [a]),
          hallazgo(passe_compose, 2, 3, [b])].

% Un tipo sin prioridad declarada usa el valor por defecto (20) y gana a la
% elisión (10).
test(tipo_sin_prioridad_gana_a_elision) :-
    detector:resolver_hallazgos(
        [hallazgo(elision, 0, 2, [x]),
         hallazgo(otra, 1, 2, [y])],
        R),
    R == [hallazgo(otra, 1, 2, [y])].

test(duplicados_se_descartan) :-
    detector:resolver_hallazgos(
        [hallazgo(elision, 1, 3, [x]),
         hallazgo(elision, 1, 3, [x])],
        R),
    R == [hallazgo(elision, 1, 3, [x])].

test(conserva_orden_de_aparicion) :-
    detector:resolver_hallazgos(
        [hallazgo(elision, 5, 7, [b]),
         hallazgo(edad, 0, 2, [a])],
        R),
    R == [hallazgo(edad, 0, 2, [a]),
          hallazgo(elision, 5, 7, [b])].

:- end_tests(conflictos).

:- begin_tests(web).

test(web_sin_errores_pinta_bloque_ok) :-
    phrase(web:resultados([]), Tokens),
    memberchk('¡Bien! No se detectaron errores de francés.', Tokens).

test(web_con_error_no_pinta_bloque_ok) :-
    phrase(web:resultados([diagnostico(elision, span(1, 3, 0, 0),
                                       'desc', 'regla', 'correccion', 'ejercicio')]),
           Tokens),
    \+ memberchk('¡Bien! No se detectaron errores de francés.', Tokens).

% El título ya incluye el tipo; no se duplica con un badge aparte.
test(web_no_duplica_titulo) :-
    phrase(web:resultado_item(diagnostico(elision, span(0, 1, 0, 0),
                                          'desc', 'regla', 'correccion', 'ejercicio')),
           Tokens),
    memberchk('Error detectado: elision', Tokens),
    \+ memberchk(elision, Tokens).

:- end_tests(web).

:- begin_tests(catalogo).

test(error_titulo_edad) :-
    errores:error_titulo(edad, 'Error de edad').

test(error_ejemplo_edad) :-
    errores:error_ejemplo(edad, 'je suis 25 ans', 'j\'ai 25 ans').

test(error_ejemplo_subjuntivo) :-
    errores:error_ejemplo(subjuntivo, 'il faut que tu viens', 'il faut que tu viennes').

test(error_descripcion_sin_prefijo) :-
    errores:error_descripcion(edad, Desc),
    \+ sub_atom(Desc, 0, _, _, 'Error de').

test(web_catalogo_incluye_tipos) :-
    phrase(web:catalogo_errores, Tokens),
    memberchk('Error de edad', Tokens),
    memberchk('Error de elisión', Tokens),
    memberchk('Error de subjuntivo', Tokens).

test(web_catalogo_muestra_ejemplos) :-
    phrase(web:catalogo_errores, Tokens),
    memberchk('il faut que tu viennes', Tokens),
    memberchk('je m\'appelle', Tokens).

test(error_titulo_concordancia_sv) :-
    errores:error_titulo(concordancia_sv, 'Error de concordancia sujeto-verbo').

test(error_ejemplo_concordancia_sv) :-
    errores:error_ejemplo(concordancia_sv,
                          'ils parle français',
                          'ils parlent français').

test(web_catalogo_incluye_concordancia_sv) :-
    phrase(web:catalogo_errores, Tokens),
    memberchk('Error de concordancia sujeto-verbo', Tokens).

:- end_tests(catalogo).

:- begin_tests(cli).

test(cli_opcion_numerica) :-
    cli:opcion_de_linea("  2  ", 2).

test(cli_opcion_no_numerica) :-
    \+ cli:opcion_de_linea("abc.", _).

test(cli_opcion_vacia) :-
    \+ cli:opcion_de_linea("   ", _).

:- end_tests(cli).

% ------------------------------------------------------------------
% Fase B — contratos del AST y detección de subjuntivo.
% ------------------------------------------------------------------

% Puente de test: falla limpio mientras gramatica.pl no exista, y llama
% al módulo real en cuanto se cree.
parsear_fase_b(Toks, AST) :-
    current_predicate(gramatica:parsear/2),
    gramatica:parsear(Toks, AST).

:- begin_tests(fase_b_subjuntivo).

% --- Parser (Track 2) ---

test(parsea_il_faut_que) :-
    tokenizar:tokenizar_con_pos('il faut que tu viens', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(_, _, sub(que, _, span(2, 5)), span(0, 5)).

% El parser captura los rasgos del verbo subordinado. "viens" es ambiguo
% (1sg y 2sg), así que no se fija número/persona: la regla de subjuntivo usa
% los rasgos del sujeto.
test(parsea_verbo_venir) :-
    tokenizar:tokenizar_con_pos('il faut que tu viens', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(_, _, sub(que, Sub, _), _),
    Sub = oracion(_,
                  sv(verbo(_, venir, presente, indicativo, _, _, span(4, 5)),
                     _, _, _),
                  _, _).

% Permisivo: nunca falla, ni con palabras desconocidas ni con entrada vacía.
test(parsear_no_falla_con_desconocida) :-
    tokenizar:tokenizar_con_pos('bonjour', Toks),
    parsear_fase_b(Toks, _).

test(parsear_vacio) :-
    parsear_fase_b([], _).

% --- Detector ast (Track 3) ---

test(detecta_subjuntivo) :-
    detector:detectar('il faut que tu viens',
                      [hallazgo(subjuntivo, 4, 5, [viennes])]).

test(detecta_subjuntivo_avoir) :-
    detector:detectar('il faut que tu as',
                      [hallazgo(subjuntivo, 4, 5, [aies])]).

% Un verbo ya en subjuntivo no se marca.
test(no_detecta_subjuntivo_correcto) :-
    detector:detectar('il faut que tu viennes', []).

% En los -er, 1sg indicativo y subjuntivo coinciden: no hay error.
test(no_detecta_parler_1sg) :-
    detector:detectar('il faut que je parle', []).

% --- Corrector y API end-to-end ---

test(corrige_subjuntivo) :-
    corrector:corregir_texto('il faut que tu viens', C),
    C == "il faut que tu viennes".

test(corrige_subjuntivo_compuesto) :-
    corrector:corregir_texto('je me appelle et il faut que tu viens', C),
    C == "je m'appelle et il faut que tu viennes".

test(api_subjuntivo) :-
    api:diagnosticar('il faut que tu viens',
        resultado([diagnostico(subjuntivo, span(4, 5, _, _), _, _, _, _)], C)),
    C == "il faut que tu viennes".

:- end_tests(fase_b_subjuntivo).

:- begin_tests(concordancia_sv).

% --- Detección ---

test(detecta_tu_est) :-
    detector:detectar('tu est', [hallazgo(concordancia_sv, 1, 2, [es])]).

test(detecta_ils_est) :-
    detector:detectar('ils est', [hallazgo(concordancia_sv, 1, 2, [sont])]).

test(detecta_nous_etes) :-
    detector:detectar('nous êtes', [hallazgo(concordancia_sv, 1, 2, [sommes])]).

test(detecta_vous_sommes) :-
    detector:detectar('vous sommes', [hallazgo(concordancia_sv, 1, 2, [êtes])]).

test(detecta_tu_parle) :-
    detector:detectar('tu parle', [hallazgo(concordancia_sv, 1, 2, [parles])]).

test(detecta_il_parlent) :-
    detector:detectar('il parlent', [hallazgo(concordancia_sv, 1, 2, [parle])]).

test(detecta_nous_parles) :-
    detector:detectar('nous parles', [hallazgo(concordancia_sv, 1, 2, [parlons])]).

% --- Falsos positivos ---

% "parle" es válido para 1sg y 3sg: no debe marcarse con "il".
test(sin_falso_positivo_ambiguo) :-
    detector:detectar('il parle', []).

test(sin_falso_positivo_formas_correctas) :-
    detector:detectar('tu parles', []),
    detector:detectar('ils parlent', []),
    detector:detectar('nous parlons', []),
    detector:detectar('vous parlez', []).

% La concordancia no debe pisar la detección de edad.
test(sin_concordancia_en_edad) :-
    detector:detectar('je suis 25 ans', [hallazgo(edad, 0, 2, _)]),
    detector:detectar('tu es 25 ans', [hallazgo(edad, 0, 2, _)]).

% En "il faut que ..." la subordinada la resuelve subjuntivo, no concordancia.
test(subjuntivo_tiene_prioridad) :-
    detector:detectar('il faut que tu viens',
                      [hallazgo(subjuntivo, 4, 5, [viennes])]).

% --- Corrector y API ---

test(corrige_tu_est) :-
    corrector:corregir_texto('tu est', C),
    C == "tu es".

test(corrige_ils_parle) :-
    corrector:corregir_texto('ils parle', C),
    C == "ils parlent".

test(api_concordancia_sv) :-
    api:diagnosticar('ils parle',
        resultado([diagnostico(concordancia_sv, span(1, 2, _, _), _, _, _, _)], C)),
    C == "ils parlent".

% --- Interacción elisión / concordancia (corrección en fases) ---

% La elisión emite un hallazgo que solapa con la corrección del verbo; el
% corrector debe aplicar primero la gramática y la elisión después.
test(detecta_solape_je_est) :-
    detector:detectar('je est', Hs),
    memberchk(hallazgo(elision, _, _, _), Hs),
    memberchk(hallazgo(concordancia_sv, _, _, _), Hs).

test(corrige_je_est) :-
    corrector:corregir_texto('je est', C),
    C == "je suis".

test(corrige_je_es) :-
    corrector:corregir_texto('je es', C),
    C == "je suis".

test(corrige_je_a_edad) :-
    corrector:corregir_texto('je a 25 ans', C),
    C == "j'ai 25 ans".

test(corrige_subjuntivo_je_ai) :-
    corrector:corregir_texto('il faut que je ai', C),
    C == "il faut que j'aie".

% Errores encadenados: la segunda pasada aplica la edad tras la concordancia.
test(corrige_encadenado_tu_est_edad) :-
    corrector:corregir_texto('tu est 25 ans', C),
    C == "tu as 25 ans".

test(corrige_encadenado_je_est_edad) :-
    corrector:corregir_texto('je est 25 ans', C),
    C == "j'ai 25 ans".

:- end_tests(concordancia_sv).

:- begin_tests(ast_gram).

% AST de referencia para "il faut que tu viens".
ast_ejemplo(
    oracion(
        sn(il, sg, 3, span(0, 1)),
        sv(verbo(faut, falloir, presente, indicativo, sg, 3, span(1, 2)),
           sg, 3, span(1, 2)),
        sub(que,
            oracion(
                sn(tu, sg, 2, span(3, 4)),
                sv(verbo(viens, venir, presente, indicativo, sg, 1, span(4, 5)),
                   sg, 1, span(4, 5)),
                ninguno,
                span(3, 5)),
            span(2, 5)),
        span(0, 5))).

test(ast_span_oracion) :-
    ast_ejemplo(AST),
    ast_gram:ast_span(AST, span(0, 5)).

test(ast_span_verbo_subordinado, [nondet]) :-
    ast_ejemplo(AST),
    ast_gram:ast_nodos(AST, verbo(_, venir, _, _, _, _, Span)),
    Span == span(4, 5).

test(ast_hijos_oracion_sin_sub, [nondet]) :-
    ast_gram:ast_hijos(
        oracion(sn(je, sg, 1, span(0, 1)),
                sv(verbo(parle, parler, presente, indicativo, sg, 1, span(1, 2)),
                   sg, 1, span(1, 2)),
                ninguno,
                span(0, 2)),
        [SN, SV]),
    SN = sn(je, _, _, _),
    SV = sv(verbo(parle, _, _, _, _, _, _), _, _, _).

test(ast_hijos_oracion_con_sub) :-
    ast_ejemplo(AST),
    ast_gram:ast_hijos(AST, Hijos),
    length(Hijos, 3),
    member(sub(que, _, _), Hijos).

test(ast_hijos_hoja) :-
    ast_gram:ast_hijos(verbo(faut, falloir, presente, indicativo, sg, 3,
                             span(1, 2)),
                       []).

test(ast_hijos_ninguno) :-
    ast_gram:ast_hijos(ninguno, []).

test(ast_nodos_incluye_raiz, [nondet]) :-
    ast_ejemplo(AST),
    ast_gram:ast_nodos(AST, AST).

test(ast_nodos_encuentra_sub, [nondet]) :-
    ast_ejemplo(AST),
    ast_gram:ast_nodos(AST, sub(que, _, _)).

test(ast_nodos_encuentra_dos_oraciones) :-
    ast_ejemplo(AST),
    findall(S, ast_gram:ast_nodos(AST, oracion(_, _, _, S)), Spans),
    Spans == [span(0, 5), span(3, 5)].

% Un funtor que no está en la tabla falla, igual que el antiguo span_de/3.
test(ast_span_desconocido_falla, [fail]) :-
    ast_gram:ast_span(nodo_raro(a, b), _).

% --- Verbo compuesto (auxiliar + participio) ---

ast_compuesto(
    oracion(
        sn(il, sg, 3, span(0, 1)),
        sv(verbo_compuesto(
               aux(a, avoir, sg, 3, span(1, 2)),
               part(allé, aller, m, sg, span(2, 3)),
               span(1, 3)),
           sg, 3, span(1, 3)),
        ninguno,
        span(0, 3))).

test(ast_span_verbo_compuesto, [nondet]) :-
    ast_compuesto(AST),
    ast_gram:ast_nodos(AST, VC),
    VC = verbo_compuesto(_, _, span(1, 3)).

test(ast_span_aux_y_part, [nondet]) :-
    ast_compuesto(AST),
    ast_gram:ast_nodos(AST, aux(a, avoir, sg, 3, span(1, 2))),
    ast_gram:ast_nodos(AST, part(allé, aller, m, sg, span(2, 3))).

test(ast_hijos_sv_compuesto, [nondet]) :-
    ast_compuesto(AST),
    AST = oracion(_, SV, _, _),
    ast_gram:ast_hijos(SV, [Aux, Part]),
    Aux = aux(a, avoir, _, _, _),
    Part = part(allé, aller, _, _, _).

test(ast_hijos_aux_hoja) :-
    ast_gram:ast_hijos(aux(a, avoir, sg, 3, span(1, 2)), []).

test(ast_hijos_part_hoja) :-
    ast_gram:ast_hijos(part(allé, aller, m, sg, span(2, 3)), []).

:- end_tests(ast_gram).

:- begin_tests(passe_compose_datos).

test(auxiliar_aller_etre) :-
    conjugaciones:auxiliar(aller, etre).

test(auxiliar_parler_avoir) :-
    conjugaciones:auxiliar(parler, avoir).

test(participio_aller_femenino_plural) :-
    conjugaciones:participio(aller, allées, f, pl).

test(participio_naitre_femenino) :-
    conjugaciones:participio(naître, née, f, sg).

test(forma_auxiliar_suis) :-
    conjugaciones:forma_auxiliar(suis, etre, sg, 1).

test(forma_auxiliar_ont, [nondet]) :-
    conjugaciones:forma_auxiliar(ont, avoir, pl, 3).

test(genero_elle) :-
    lexico:genero_pronombre(elle, f).

test(genero_je_desconocido) :-
    lexico:genero_pronombre(je, desconocido).

:- end_tests(passe_compose_datos).

:- begin_tests(passe_compose_parser).

test(parsea_auxiliar_avoir) :-
    tokenizar:tokenizar_con_pos('il a allé', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(sn(il, sg, 3, _),
                  sv(verbo_compuesto(aux(a, avoir, sg, 3, span(1, 2)),
                                     part(allé, aller, m, sg, span(2, 3)),
                                     span(1, 3)),
                     sg, 3, span(1, 3)),
                  ninguno,
                  span(0, 3)).

test(parsea_auxiliar_etre) :-
    tokenizar:tokenizar_con_pos('il est allé', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(_, sv(verbo_compuesto(aux(est, etre, sg, 3, _),
                                        part(allé, aller, _, _, _), _),
                        _, _, _), _, _).

test(parsea_femenino_plural) :-
    tokenizar:tokenizar_con_pos('elles sont allées', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(sn(elles, pl, 3, _),
                  sv(verbo_compuesto(aux(sont, etre, pl, 3, _),
                                     part(allées, aller, f, pl, _), _),
                     pl, 3, _), _, _).

test(parsea_jai_fusionado) :-
    tokenizar:tokenizar_con_pos('j\'ai allé', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(sn(je, sg, 1, span(0, 1)),
                  sv(verbo_compuesto(aux(ai, avoir, sg, 1, span(0, 1)),
                                     part(allé, aller, m, sg, span(1, 2)),
                                     span(0, 2)),
                     sg, 1, span(0, 2)),
                  ninguno,
                  span(0, 2)).

test(parsea_jai_avoir_sin_concordancia) :-
    tokenizar:tokenizar_con_pos('j\'ai mangé', Toks),
    parsear_fase_b(Toks, AST),
    AST = oracion(_, sv(verbo_compuesto(aux(ai, avoir, sg, 1, _),
                                        part(mangé, manger, _, _, _), _),
                        _, _, _), _, _).

:- end_tests(passe_compose_parser).

:- begin_tests(passe_compose_regla).

test(corrige_auxiliar_avoir) :-
    corrector:corregir_texto('il a allé', C),
    C == "il est allé".

test(corrige_auxiliar_y_participio) :-
    corrector:corregir_texto('elle a allé', C),
    C == "elle est allée".

test(corrige_plural) :-
    corrector:corregir_texto('ils ont allé', C),
    C == "ils sont allés".

test(corrige_jai_fusionado) :-
    corrector:corregir_texto('j\'ai allé', C),
    C == "je suis allé".

test(acepta_je_femenino) :-
    corrector:corregir_texto('je suis allée', C),
    C == "je suis allée".

test(acepta_elle_concordada) :-
    corrector:corregir_texto('elle est allée', C),
    C == "elle est allée".

test(acepta_auxiliar_correcto) :-
    corrector:corregir_texto('il est allé', C),
    C == "il est allé".

test(no_marca_verbo_avoir) :-
    corrector:corregir_texto('j\'ai mangé', C),
    C == "j'ai mangé".

test(subjuntivo_sigue_funcionando) :-
    corrector:corregir_texto('il faut que tu viens', C),
    C == "il faut que tu viennes".

test(dos_hallazgos_disjuntos) :-
    detector:detectar('elle a allé', Hs),
    Hs = [hallazgo(passe_compose, 1, 2, [est]),
          hallazgo(passe_compose, 2, 3, [allée])].

test(catalogo_incluye_passe_compose) :-
    errores:error_titulo(passe_compose, 'Error de passé composé'),
    errores:error_ejemplo(passe_compose, 'j\'ai allé', 'je suis allé').

% Con avoir también se corrige la persona del auxiliar, siempre que el token ya
% sea una forma de avoir.
test(corrige_auxiliar_avoir_persona) :-
    corrector:corregir_texto('tu a mangé', C),
    C == "tu as mangé".

test(corrige_auxiliar_avoir_tercera) :-
    corrector:corregir_texto('il ai mangé', C),
    C == "il a mangé".

test(acepta_avoir_correcto) :-
    corrector:corregir_texto('ils ont mangé', C),
    C == "ils ont mangé".

% "je suis mangé" puede ser pasiva: no se marca.
test(no_marca_posible_pasiva) :-
    corrector:corregir_texto('je suis mangé', C),
    C == "je suis mangé".

:- end_tests(passe_compose_regla).

:- begin_tests(passe_compose_borde).

% "vous" puede ser singular de cortesía o plural: las cuatro formas del
% participio son válidas y no deben corregirse.
test(vous_singular_masculino) :-
    corrector:corregir_texto('vous êtes allé', C),
    C == "vous êtes allé".

test(vous_singular_femenino) :-
    corrector:corregir_texto('vous êtes allée', C),
    C == "vous êtes allée".

test(vous_plural_masculino) :-
    corrector:corregir_texto('vous êtes allés', C),
    C == "vous êtes allés".

test(vous_plural_femenino) :-
    corrector:corregir_texto('vous êtes allées', C),
    C == "vous êtes allées".

test(vous_corrige_auxiliar) :-
    corrector:corregir_texto('vous a allé', C),
    C == "vous êtes allé".

% "on" puede significar "nosotros": también se aceptan las cuatro formas.
test(on_singular_masculino) :-
    corrector:corregir_texto('on est allé', C),
    C == "on est allé".

test(on_plural_masculino) :-
    corrector:corregir_texto('on est allés', C),
    C == "on est allés".

test(on_singular_femenino) :-
    corrector:corregir_texto('on est allée', C),
    C == "on est allée".

test(on_plural_femenino) :-
    corrector:corregir_texto('on est allées', C),
    C == "on est allées".

% Persona del auxiliar con être.
test(auxiliar_etre_persona_incorrecta) :-
    corrector:corregir_texto('il es allé', C),
    C == "il est allé".

test(auxiliar_etre_plural_incorrecto) :-
    corrector:corregir_texto('ils est allé', C),
    C == "ils sont allés".

% Dirección avoir -> être con participio ya concordado.
test(direccion_avoir_etre_plural) :-
    corrector:corregir_texto('nous avons allé', C),
    C == "nous sommes allés".

% Concordancia del participio.
test(participio_genero_incorrecto) :-
    corrector:corregir_texto('il est allée', C),
    C == "il est allé".

test(participio_numero_incorrecto) :-
    corrector:corregir_texto('j\'ai allés', C),
    C == "je suis allé".

test(participio_femenino_con_auxiliar_incorrecto) :-
    corrector:corregir_texto('j\'ai allée', C),
    C == "je suis allée".

test(participio_femenino_valido) :-
    corrector:corregir_texto('je suis allée', C),
    C == "je suis allée".

% Verbos irregulares de être.
test(irregular_venir) :-
    corrector:corregir_texto('elle a venu', C),
    C == "elle est venue".

test(irregular_naitre) :-
    corrector:corregir_texto('il a né', C),
    C == "il est né".

test(irregular_mourir) :-
    corrector:corregir_texto('elle a mort', C),
    C == "elle est morte".

test(irregular_rester) :-
    corrector:corregir_texto('il a resté', C),
    C == "il est resté".

% Verbos de avoir con auxiliar correcto no se tocan.
test(avoir_etre_participio) :-
    corrector:corregir_texto('il a été', C),
    C == "il a été".

test(avoir_avoir_participio) :-
    corrector:corregir_texto('elle a eu', C),
    C == "elle a eu".

% El corrector conserva mayúscula y puntuación.
test(preserva_mayuscula_puntuacion) :-
    corrector:corregir_texto('Il a allé.', C),
    C == "Il est allé.".

test(preserva_fusion_mayuscula) :-
    corrector:corregir_texto('J\'ai allé.', C),
    C == "Je suis allé.".

% Aplicar la corrección dos veces no cambia el resultado.
test(idempotente) :-
    corrector:corregir_texto('elle a allé', C1),
    corrector:corregir_texto(C1, C2),
    C2 == C1.

% API: dos diagnósticos con spans de caracteres disjuntos.
test(api_dos_hallazgos) :-
    api:diagnosticar('elle a allé',
        resultado([diagnostico(passe_compose, span(1, 2, _, _), _, _, _, _),
                   diagnostico(passe_compose, span(2, 3, _, _), _, _, _, _)],
                  C)),
    C == "elle est allée".

test(api_jai_span_fusionado) :-
    api:diagnosticar('j\'ai allé',
        resultado([diagnostico(passe_compose, span(0, 1, _, _), _, _, _, _)],
                  C)),
    C == "je suis allé".

:- end_tests(passe_compose_borde).

% ------------------------------------------------------------------
% Corpus de pruebas manuales: la misma fuente que alimenta /pruebas.
% ------------------------------------------------------------------

:- begin_tests(pruebas_manuales).

% Todo caso debe pertenecer a un grupo declarado (evita huérfanos).
test(corpus_sin_grupo_huerfano) :-
    forall(pruebas:caso(Grupo, _, _, _, _), pruebas:grupo(Grupo, _)).

% El corpus no puede mentir: cada fila debe coincidir con el motor real.
test(corpus_coincide_con_el_motor) :-
    forall(pruebas:caso(_, Entrada, N, Tipos, Corregida),
        ( api:diagnosticar(Entrada, resultado(Diagnosticos, C)),
          length(Diagnosticos, N),
          findall(Tipo,
              member(diagnostico(Tipo, _, _, _, _, _), Diagnosticos),
              TiposReal),
          msort(TiposReal, A),
          msort(Tipos, B),
          A == B,
          C == Corregida
        )).

% La página /pruebas no debe pintar ningún ❌.
test(pagina_sin_fallos) :-
    once(phrase(web:pruebas_manuales, Tokens)),
    \+ memberchk('❌', Tokens).

:- end_tests(pruebas_manuales).
