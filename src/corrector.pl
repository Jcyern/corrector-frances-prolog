% Corrector de errores - Sistema Experto en Francés
% Corrige "je suis X ans" a "j'ai X ans" (versión ground)

% Casos específicos (ground)
corregir_edad('je suis 25 ans', 'j\'ai 25 ans').
corregir_edad('je suis 30 ans', 'j\'ai 30 ans').

% Versión con variable (no ground, para testing)
corregir_edad_vars(Original, Corregida) :-
    Original = [je,suis,E|_],
    atom_number(E, Edad),
    Corregida = [j,ai,E|_].

% Demo
demo :-
    corregir_edad('je suis 25 ans', Resultado),
    format('Corregido: ~w~n', [Resultado]),
    halt.