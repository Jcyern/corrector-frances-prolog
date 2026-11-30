:- module(corrector, [corregir/3, corregir_edad/2]).

:- use_module(tokenizar).
:- use_module(elision).

% corregir(+Tipo, +Original, -Corregida) se resuelve en api.pl; aquí se
% implementa la corrección concreta de cada error.
% - edad: transforma "je suis X ans" en "j'ai X ans".
% - elision: fusiona clítico + vocal en "clítico'vocal".

corregir(edad, Original, Corregida) :-
    corregir_edad(Original, Corregida).
corregir(elision, Original, Corregida) :-
    elision:corregir_elision(Original, Corregida).

corregir_edad(Original, Corregida) :-
    tokenizar:tokenizar(Original, Tokens),
    append(_Ant, [je,suis,E|_Desp], Tokens),
    atom_number(E, Numero),
    !,
    format(string(Corregida), 'j\'ai ~w ans', [Numero]).
