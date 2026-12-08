:- module(lexico, [pronombre/3, genero_pronombre/2]).

% pronombre(+Atomo, -Numero, -Persona)
%   Numero  = sg | pl
%   Persona = 1..3
% Base de conocimiento mínima de pronombres sujeto franceses. El parser no
% comprueba concordancia con el verbo: solo captura los rasgos del pronombre.
%
% Orden de personas: je, tu, il/elle/on, nous, vous, ils/elles.

pronombre(je,    sg, 1).
pronombre(tu,    sg, 2).
pronombre(il,    sg, 3).
pronombre(elle,  sg, 3).
pronombre(on,    sg, 3).
pronombre(nous,  pl, 1).
pronombre(vous,  pl, 2).
pronombre(ils,   pl, 3).
pronombre(elles, pl, 3).

% genero_pronombre(+Atomo, -Genero)
%   Genero = m | f | desconocido
% Solo il/elle/ils/elles fijan el género. En je/tu/nous/vous/on se deja
% desconocido para no "corregir" una forma femenina válida ("je suis allée").
genero_pronombre(il,    m).
genero_pronombre(elle,  f).
genero_pronombre(ils,   m).
genero_pronombre(elles, f).
genero_pronombre(je,    desconocido).
genero_pronombre(tu,    desconocido).
genero_pronombre(nous,  desconocido).
genero_pronombre(vous,  desconocido).
genero_pronombre(on,    desconocido).
