:- module(pruebas,
          [ grupo/2,
            nota_grupo/2,
            caso/5
          ]).

% Corpus de pruebas manuales de la interfaz web.
% Es la fuente única de verdad: la página /pruebas y los tests de
% test/run_tests.pl leen estos mismos hechos, así que no pueden contradecirse.
%
% caso(+Grupo, +Entrada, +NumErroresEsperados, +TiposEsperados, +CorregidaEsperada)
%   Entrada y Corregida son strings (double_quotes = string, el default de SWI).
%   TiposEsperados es la lista de tipos de diagnóstico, en orden de aparición.

% --- Grupos ---
grupo(edad,            'Edad: se usa "ser" donde va "tener"').
grupo(elision,         'Elisión: falta el apóstrofo').
grupo(concordancia_sv, 'Concordancia sujeto-verbo').
grupo(subjuntivo,      'Subjuntivo tras "il faut que"').
grupo(passe_compose,   'Passé composé: auxiliar y participio').
grupo(conflictos,      'Combinados y conflictos entre reglas').
grupo(sin_error,       'Casos que NO deben dar error').

% --- Notas opcionales por grupo ---
nota_grupo(passe_compose,
    'En "elle a allé" y "nous avons allé" salen 2 errores: se corrige el auxiliar y la concordancia del participio. No es un duplicado.').
nota_grupo(conflictos,
    'En "je a allé" no debe aparecer elisión. En "je a mangé" solo se reporta el auxiliar, pero la oración final ya aplica la elisión.').
nota_grupo(sin_error,
    '"le hibou" y "le yacht" son falsos positivos clásicos: la h es aspirada y la y es consonántica, así que no deben elidir.').

% --- Edad ---
caso(edad, "je suis 25 ans",       1, [edad], "j'ai 25 ans").
caso(edad, "tu es 30 ans",         1, [edad], "tu as 30 ans").
caso(edad, "il est 25 ans",        1, [edad], "il a 25 ans").
caso(edad, "nous sommes 25 ans",   1, [edad], "nous avons 25 ans").
caso(edad, "vous êtes 30 ans",     1, [edad], "vous avez 30 ans").
caso(edad, "ils sont 25 ans",      1, [edad], "ils ont 25 ans").

% --- Elisión ---
caso(elision, "je me appelle",     1, [elision], "je m'appelle").
caso(elision, "le enfant",         1, [elision], "l'enfant").
caso(elision, "si il vient",       1, [elision], "s'il vient").
caso(elision, "puisque il vient",  1, [elision], "puisqu'il vient").
caso(elision, "le hôpital",        1, [elision], "l'hôpital").

% --- Concordancia sujeto-verbo ---
caso(concordancia_sv, "tu est",     1, [concordancia_sv], "tu es").
caso(concordancia_sv, "ils parle",  1, [concordancia_sv], "ils parlent").
caso(concordancia_sv, "nous êtes",  1, [concordancia_sv], "nous sommes").
caso(concordancia_sv, "vous sommes", 1, [concordancia_sv], "vous êtes").

% --- Subjuntivo ---
caso(subjuntivo, "il faut que tu viens", 1, [subjuntivo], "il faut que tu viennes").
caso(subjuntivo, "il faut que tu as",    1, [subjuntivo], "il faut que tu aies").
caso(subjuntivo, "il faut que je ai",    1, [subjuntivo], "il faut que j'aie").

% --- Passé composé ---
caso(passe_compose, "il a allé",       1, [passe_compose], "il est allé").
caso(passe_compose, "elle a allé",     2, [passe_compose, passe_compose], "elle est allée").
caso(passe_compose, "j'ai allé",       1, [passe_compose], "je suis allé").
caso(passe_compose, "tu a mangé",      1, [passe_compose], "tu as mangé").
caso(passe_compose, "nous avons allé", 2, [passe_compose, passe_compose], "nous sommes allés").

% --- Combinados y conflictos entre reglas ---
caso(conflictos, "je a allé",                        1, [passe_compose], "je suis allé").
caso(conflictos, "je a mangé",                       1, [passe_compose], "j'ai mangé").
caso(conflictos, "je a 25 ans",                      1, [concordancia_sv], "j'ai 25 ans").
caso(conflictos, "je est",                           1, [concordancia_sv], "je suis").
caso(conflictos, "tu est 25 ans",                    1, [concordancia_sv], "tu as 25 ans").
caso(conflictos, "je est 25 ans",                    1, [concordancia_sv], "j'ai 25 ans").
caso(conflictos, "je me appelle et je suis 25 ans",  2, [elision, edad], "je m'appelle et j'ai 25 ans").

% --- Sin errores ---
caso(sin_error, "j'ai 25 ans",            0, [], "j'ai 25 ans").
caso(sin_error, "je suis allé",           0, [], "je suis allé").
caso(sin_error, "il est allé",            0, [], "il est allé").
caso(sin_error, "elle est allée",         0, [], "elle est allée").
caso(sin_error, "tu as mangé",            0, [], "tu as mangé").
caso(sin_error, "ils parlent",            0, [], "ils parlent").
caso(sin_error, "il faut que tu viennes", 0, [], "il faut que tu viennes").
caso(sin_error, "le hibou",               0, [], "le hibou").
caso(sin_error, "le yacht",               0, [], "le yacht").
caso(sin_error, "vous êtes allé",         0, [], "vous êtes allé").
