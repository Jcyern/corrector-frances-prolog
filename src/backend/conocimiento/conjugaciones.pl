:- module(conjugaciones,
          [ conj/6,
            indicativo/4,
            subjuntivo/4,
            lema_de/2
          ]).

% conj(?Lemma, ?Tiempo, ?Modo, ?Numero, ?Persona, ?Forma)
%   Tiempo  = presente
%   Modo    = indicativo | subjuntivo
%   Numero  = sg | pl
%   Persona = 1..3
%   Forma   = forma verbal LIMPIA (sin pronombre ni elisión):
%             ai, aie, aille, vienes, viennes...
% El parser se encarga de quitar el prefijo j'/qu' cuando el token viene
% fusionado ("j'ai", "qu'il").
%
% Orden de personas en los bloques: je, tu, il/elle/on, nous, vous, ils/elles.

% --- être ---
conj(etre, presente, indicativo, sg, 1, suis).
conj(etre, presente, indicativo, sg, 2, es).
conj(etre, presente, indicativo, sg, 3, est).
conj(etre, presente, indicativo, pl, 1, sommes).
conj(etre, presente, indicativo, pl, 2, 'êtes').
conj(etre, presente, indicativo, pl, 3, sont).
conj(etre, presente, subjuntivo, sg, 1, sois).
conj(etre, presente, subjuntivo, sg, 2, sois).
conj(etre, presente, subjuntivo, sg, 3, soit).
conj(etre, presente, subjuntivo, pl, 1, soyons).
conj(etre, presente, subjuntivo, pl, 2, soyez).
conj(etre, presente, subjuntivo, pl, 3, soient).

% --- avoir ---
conj(avoir, presente, indicativo, sg, 1, ai).
conj(avoir, presente, indicativo, sg, 2, as).
conj(avoir, presente, indicativo, sg, 3, a).
conj(avoir, presente, indicativo, pl, 1, avons).
conj(avoir, presente, indicativo, pl, 2, avez).
conj(avoir, presente, indicativo, pl, 3, ont).
conj(avoir, presente, subjuntivo, sg, 1, aie).
conj(avoir, presente, subjuntivo, sg, 2, aies).
conj(avoir, presente, subjuntivo, sg, 3, ait).
conj(avoir, presente, subjuntivo, pl, 1, ayons).
conj(avoir, presente, subjuntivo, pl, 2, ayez).
conj(avoir, presente, subjuntivo, pl, 3, aient).

% --- aller ---
conj(aller, presente, indicativo, sg, 1, vais).
conj(aller, presente, indicativo, sg, 2, vas).
conj(aller, presente, indicativo, sg, 3, va).
conj(aller, presente, indicativo, pl, 1, allons).
conj(aller, presente, indicativo, pl, 2, allez).
conj(aller, presente, indicativo, pl, 3, vont).
conj(aller, presente, subjuntivo, sg, 1, aille).
conj(aller, presente, subjuntivo, sg, 2, ailles).
conj(aller, presente, subjuntivo, sg, 3, aille).
conj(aller, presente, subjuntivo, pl, 1, allions).
conj(aller, presente, subjuntivo, pl, 2, alliez).
conj(aller, presente, subjuntivo, pl, 3, aillent).

% --- faire ---
conj(faire, presente, indicativo, sg, 1, fais).
conj(faire, presente, indicativo, sg, 2, fais).
conj(faire, presente, indicativo, sg, 3, fait).
conj(faire, presente, indicativo, pl, 1, faisons).
conj(faire, presente, indicativo, pl, 2, faites).
conj(faire, presente, indicativo, pl, 3, font).
conj(faire, presente, subjuntivo, sg, 1, fasse).
conj(faire, presente, subjuntivo, sg, 2, fasses).
conj(faire, presente, subjuntivo, sg, 3, fasse).
conj(faire, presente, subjuntivo, pl, 1, fassions).
conj(faire, presente, subjuntivo, pl, 2, fassiez).
conj(faire, presente, subjuntivo, pl, 3, fassent).

% --- venir ---
conj(venir, presente, indicativo, sg, 1, viens).
conj(venir, presente, indicativo, sg, 2, vienes).
conj(venir, presente, indicativo, sg, 3, vient).
conj(venir, presente, indicativo, pl, 1, venons).
conj(venir, presente, indicativo, pl, 2, venez).
conj(venir, presente, indicativo, pl, 3, viennent).
conj(venir, presente, subjuntivo, sg, 1, vienne).
conj(venir, presente, subjuntivo, sg, 2, viennes).
conj(venir, presente, subjuntivo, sg, 3, vienne).
conj(venir, presente, subjuntivo, pl, 1, venions).
conj(venir, presente, subjuntivo, pl, 2, veniez).
conj(venir, presente, subjuntivo, pl, 3, viennent).

% --- prendre ---
conj(prendre, presente, indicativo, sg, 1, prends).
conj(prendre, presente, indicativo, sg, 2, prends).
conj(prendre, presente, indicativo, sg, 3, prend).
conj(prendre, presente, indicativo, pl, 1, prenons).
conj(prendre, presente, indicativo, pl, 2, prenez).
conj(prendre, presente, indicativo, pl, 3, prennent).
conj(prendre, presente, subjuntivo, sg, 1, prenne).
conj(prendre, presente, subjuntivo, sg, 2, prennes).
conj(prendre, presente, subjuntivo, sg, 3, prenne).
conj(prendre, presente, subjuntivo, pl, 1, prenions).
conj(prendre, presente, subjuntivo, pl, 2, preniez).
conj(prendre, presente, subjuntivo, pl, 3, prennent).

% --- pouvoir ---
conj(pouvoir, presente, indicativo, sg, 1, peux).
conj(pouvoir, presente, indicativo, sg, 2, peux).
conj(pouvoir, presente, indicativo, sg, 3, peut).
conj(pouvoir, presente, indicativo, pl, 1, pouvons).
conj(pouvoir, presente, indicativo, pl, 2, pouvez).
conj(pouvoir, presente, indicativo, pl, 3, peuvent).
conj(pouvoir, presente, subjuntivo, sg, 1, puisse).
conj(pouvoir, presente, subjuntivo, sg, 2, puisses).
conj(pouvoir, presente, subjuntivo, sg, 3, puisse).
conj(pouvoir, presente, subjuntivo, pl, 1, puissions).
conj(pouvoir, presente, subjuntivo, pl, 2, puissiez).
conj(pouvoir, presente, subjuntivo, pl, 3, puissent).

% --- vouloir ---
conj(vouloir, presente, indicativo, sg, 1, veux).
conj(vouloir, presente, indicativo, sg, 2, veux).
conj(vouloir, presente, indicativo, sg, 3, veut).
conj(vouloir, presente, indicativo, pl, 1, voulons).
conj(vouloir, presente, indicativo, pl, 2, voulez).
conj(vouloir, presente, indicativo, pl, 3, veulent).
conj(vouloir, presente, subjuntivo, sg, 1, veuille).
conj(vouloir, presente, subjuntivo, sg, 2, veuilles).
conj(vouloir, presente, subjuntivo, sg, 3, veuille).
conj(vouloir, presente, subjuntivo, pl, 1, voulions).
conj(vouloir, presente, subjuntivo, pl, 2, vouliez).
conj(vouloir, presente, subjuntivo, pl, 3, veuillent).

% --- parler (modelo regular -er) ---
conj(parler, presente, indicativo, sg, 1, parle).
conj(parler, presente, indicativo, sg, 2, parles).
conj(parler, presente, indicativo, sg, 3, parle).
conj(parler, presente, indicativo, pl, 1, parlons).
conj(parler, presente, indicativo, pl, 2, parlez).
conj(parler, presente, indicativo, pl, 3, parlent).
conj(parler, presente, subjuntivo, sg, 1, parle).
conj(parler, presente, subjuntivo, sg, 2, parles).
conj(parler, presente, subjuntivo, sg, 3, parle).
conj(parler, presente, subjuntivo, pl, 1, parlions).
conj(parler, presente, subjuntivo, pl, 2, parliez).
conj(parler, presente, subjuntivo, pl, 3, parlent).

% --- falloir (solo 3sg) ---
conj(falloir, presente, indicativo, sg, 3, faut).
conj(falloir, presente, subjuntivo, sg, 3, faille).

% --- Ayudantes (azúcar sobre conj/6) ---

indicativo(L, N, P, F) :- conj(L, presente, indicativo, N, P, F).
subjuntivo(L, N, P, F) :- conj(L, presente, subjuntivo, N, P, F).
lema_de(F, L)          :- conj(L, _, _, _, _, F).
