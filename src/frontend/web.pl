:- module(web, [servidor/0]).

% Interfaz web para el Sistema Experto en Francés.
% Servidor HTTP que recibe una oración y muestra diagnóstico + corrección + ejercicio.

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/html_write)).
:- use_module('../backend/api.pl').

:- http_handler(root(.), pagina_inicial, []).
:- http_handler(root(analizar), pagina_resultado, [method(post)]).

servidor :-
    http_server(http_dispatch, [port(8080)]),
    format('Servidor iniciado en http://localhost:8080~n'),
    thread_get_message(_).

% --- Ruta: Página inicial con formulario ---
pagina_inicial(_Request) :-
    reply_html_page(
        [ title('Sistema Experto - Francés'),
          style('body{font-family:Arial,sans-serif;margin:40px;} .card{background:#f8f9fa;border:1px solid #dee2e6;border-radius:8px;padding:20px;margin:20px 0;} input{padding:8px;font-size:16px;} button{padding:8px 16px;margin-left:8px;background:#007bff;color:white;border:none;border-radius:4px;cursor:pointer;}')
        ],
        [ h1('Detector de errores del francés'),
          form([method(post), action('/analizar')],
               [ label('Oración en francés: '),
                 textarea([name(texto), rows(3), cols(50), style('width:100%;')], ''),
                 br([]),
                 input([type(submit), value('Analizar'), style('margin-left:8px')])
               ])
        ]).

% --- Ruta: Procesar análisis y mostrar resultados ---
pagina_resultado(Request) :-
    http_parameters(Request, [ texto(Texto, [default('')]) ]),
    api:diagnosticar(Texto, Resultado),
    reply_html_page(
        [ title('Resultado - Francés'),
          style('body{font-family:Arial,sans-serif;margin:40px;} .card{background:#f8f9fa;border:1px solid #dee2e6;border-radius:8px;padding:20px;margin:20px 0;} .error-titulo{color:#dc3545;font-weight:bold;margin-bottom:10px;} .error-descripcion{margin-bottom:10px;} .error-correccion{font-weight:bold;color:#28a745;margin:10px 0;} .error-ejercicio{margin-top:10px;}')
        ],
        [ h1('Diagnóstico'),
          form([method(post), action('/analizar')],
               [ textarea([name(texto), rows(3), cols(50), style('width:100%;')], Texto),
                 br([]),
                 input([type(submit), value('Analizar de nuevo'), style('margin-left:8px')])
               ]),
          h2('Resultado'),
          \resultado(Resultado)
        ]).

% --- Renderizado de resultados (DCG sobre html_write) ---
resultado([]) -->
    html(p(class(ok), '✅ No se detectaron errores de francés')).
resultado([diagnostico(Tipo, _Pos, Desc, Regla, Corregida, Ejercicio)|Resto]) -->
    { atomic_list_concat(['Error detectado: ', Tipo], Titulo) },
    html(div(class('card'),
      [ h2(class('error-titulo'), Titulo),
        p(class('error-descripcion'), Desc),
        p(Regla),
        p(class('error-correccion'), [strong('Corrección: '), Corregida]),
        p(class('error-ejercicio'), [strong('Ejercicio: '), em(Ejercicio)]) ])),
    resultado(Resto).
