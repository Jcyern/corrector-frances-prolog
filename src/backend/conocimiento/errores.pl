:- module(errores,
          [ error_info/5,
            error_titulo/2,
            error_ejemplo/3,
            error_descripcion/2
          ]).

% error_info(Tipo, Descripcion, ReglaViolada, Correccion, PlantillaEjercicio)
% La plantilla del ejercicio es texto final: no contiene placeholders.

% Error de edad: "X être N ans" en lugar de "X avoir N ans", en cualquier persona.
error_info(edad,
    'Error de edad: en francés la edad se expresa con "avoir" (tener) en todas las personas, no con "être" (ser).',
    'Decir "je suis 25 ans" equivale literalmente a "yo soy 25 años". Lo correcto es "j\'ai 25 ans" (yo tengo 25 años). Con las demás personas: tu as, il/elle/on a, nous avons, vous avez, ils/elles ont.',
    'être + edad -> avoir + edad',
    'Completa: J\'___ ans').

% Error de elisión: "je me appelle" en lugar de "je m'appelle"
error_info(elision,
    'Error de elisión: ante vocal (o h muda), palabras como je/me/te/se/le/la/de/ne/que/ce pierden su vocal y llevan apóstrofo.',
    'Ejemplos: "je me appelle" -> "je m\'appelle"; "le enfant" -> "l\'enfant"; "que il" -> "qu\'il".',
    'clítico + vocal -> clítico + apóstrofo + vocal',
    'Corrige: Je me appelle -> Je m\'appelle').

% Error subjuntivo después de il faut que
error_info(subjuntivo,
    'Error de subjuntivo: tras "il faut que" se debe usar el subjuntivo.',
    'Ejemplo incorrecto: "Il faut que tu viens". Correcto: "Il faut que tu viennes".',
    'viens -> viennes',
    'Corrige: "Il faut que tu ___" viennes').

% Error de concordancia sujeto-verbo: el verbo no coincide con el sujeto.
error_info(concordancia_sv,
    'Error de concordancia sujeto-verbo: el verbo debe concordar con el sujeto en número y persona.',
    'Ejemplo: "ils parle" -> "ils parlent"; "tu est" -> "tu es".',
    'verbo conjugado según el sujeto',
    'Completa: Ils ___ français (parler)').

% Error de passé composé: auxiliar incorrecto y concordancia del participio.
error_info(passe_compose,
    'Error de passé composé: el auxiliar debe ser el correcto (être con los verbos de movimiento o cambio de estado, avoir con el resto) y concordar con el sujeto; con être el participio concuerda.',
    'Ejemplo: "il a allé" -> "il est allé"; "elle a allé" -> "elle est allée"; "tu a mangé" -> "tu as mangé"; "j\'ai allé" -> "je suis allé".',
    'auxiliar correcto + participio (con concordancia si es être)',
    'Corrige: J\'ai allé -> Je suis allé').

% --- Metadatos para el catálogo de errores del frontend ---
% Se mantienen aquí para que la web y la CLI no dupliquen información: al
% añadir un error nuevo, basta con darle título y ejemplos en este módulo.

error_titulo(edad,            'Error de edad').
error_titulo(elision,         'Error de elisión').
error_titulo(subjuntivo,      'Error de subjuntivo').
error_titulo(concordancia_sv, 'Error de concordancia sujeto-verbo').
error_titulo(passe_compose,   'Error de passé composé').

error_ejemplo(edad,            'je suis 25 ans',        'j\'ai 25 ans').
error_ejemplo(elision,         'je me appelle',         'je m\'appelle').
error_ejemplo(subjuntivo,      'il faut que tu viens',  'il faut que tu viennes').
error_ejemplo(concordancia_sv, 'ils parle français',    'ils parlent français').
error_ejemplo(passe_compose,   'j\'ai allé',             'je suis allé').

% error_descripcion(+Tipo, -Descripcion)
% Explicación sin el prefijo "Error de <tipo>: ", para usarla como cuerpo de
% una tarjeta del catálogo donde el título ya indica el tipo.
error_descripcion(Tipo, Descripcion) :-
    error_info(Tipo, Larga, _, _, _),
    (   atomic_list_concat([_Prefijo, Resto], ': ', Larga)
    ->  Descripcion = Resto
    ;   Descripcion = Larga
    ).
