:- module(main, [main/0, serve/0]).

% Punto de entrada único. Despacha al frontend correspondiente.
%   main/0  -> interfaz CLI
%   serve/0 -> interfaz web (HTTP en :8080)

:- use_module('frontend/cli.pl').
:- use_module('frontend/web.pl').

main :- cli:run.
serve :- web:servidor.
