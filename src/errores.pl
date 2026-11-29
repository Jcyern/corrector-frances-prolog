:- module(errores, []).

% Catálogo de errores como hechos para el sistema experto en francés
% Define los patrones deErrores típicos

% error(edad, Posicion, Edad) - Detecta "je suis 25 ans"
% Se define en detector.pl como regla de detección

% Patrones deerror conocidos
error_edad_base :- 
    % Patrón:je suis <número> ans
    je_suis_pattern.

je_suis_pattern :-
    append(Antes, [je,suis,E,ans|_], _),
    atom_number(E, Edad),
    format('Error de edad en la posición ~d: ~w debería ser "j\'ai ~d ans"~n', [length(Antes), Edad]).

% Catálogo de errores comunes en francés para estudiantes hispanohablantes
% Cada error incluye: tipo, oración original, oración corregida, explicación

% Error: "je suis 25 ans" en lugar de "j'ai 25 ans"
error_frances(edad, 'je suis 25 ans', 'j\'ai 25 ans',
    'En francés, "je suis" significa "yo soy", pero para la edad usamos "j\'ai" (yo tengo).').

% Error: olvidar la negación después de il faut que
error_subjuntivo(il_faut_que, 'Il faut que tu venies', 'Il faut que tu viennes',
    'Después de "il faut que" se usa el subjuntivo.').

% Error: confundir savoir y connaître
error_savoir_connaitre(savoir, 'Je sais la verdad', 'Je connais la verdad',
    'Saber (savoir) es conocimiento general, connaître es familiaridad.').