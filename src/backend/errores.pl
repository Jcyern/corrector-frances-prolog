:- module(errores, [error_info/5]).

% error_info(Tipo, Descripcion, ReglaViolada, Correccion, PlantillaEjercicio)
% La plantilla del ejercicio es texto final: no contiene placeholders.

% Error de edad: "je suis X ans" en lugar de "j'ai X ans"
error_info(edad,
    'Error de edad: en francés la expresión de edad usa "avoir" (tener), no "être" (ser).',
    'La oración "je suis 25 ans" significa literalmente "yo soy 25 años". La forma correcta es "j\'ai 25 ans" (yo tengo 25 años).',
    'je suis E ans -> j\'ai E ans',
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
    'Ejemplo incorrecto: "Il faut que tu vienes". Correcto: "Il faut que tu viennes".',
    'vienes -> viennes',
    'Corrige: "Il faut que tu ___" viennes').
