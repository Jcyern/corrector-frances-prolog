# Proyecto Prolog

Sistema experto en SWI-Prolog que diagnostica y corrige errores típicos del
francés en estudiantes hispanohablantes, para la asignatura de Programación
Declarativa.

## Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) (probado con 9.0.4)

## Estructura

```
src/
  backend/            # Lógica del sistema experto (sin presentación)
    tokenizar.pl      # oración -> lista de tokens
    errores.pl        # base de conocimiento (error_info/5)
    detector.pl       # motor de detección (detectar/2)
    corrector.pl      # corrección de la oración (corregir/3)
    ejercicios.pl     # generación de ejercicios (generar_ejercicio/2)
    api.pl            # orquestador puro (diagnosticar/2)
  frontend/           # Interfaces de usuario (I/O)
    cli.pl            # interfaz de línea de comandos (run/0, demo/0)
    web.pl            # servidor HTTP (servidor/0)
  main.pl             # punto de entrada: main/0 (CLI), serve/0 (web)
test/
  run_tests.pl        # pruebas unitarias (plunit)
```

La separación es estricta: `backend/` no hace I/O de presentación; `frontend/`
solo formatea/recibe datos y delega en `backend/api.pl`.

## Ejecución

Interfaz CLI:

```bash
swipl -s src/main.pl -g main -t halt
```

Demo no interactiva:

```bash
swipl -s src/main.pl -g cli:demo -t halt
```

Interfaz web (http://localhost:8080):

```bash
swipl -s src/main.pl -g serve -t halt
```

Ejecutar pruebas unitarias:

```bash
swipl -s test/run_tests.pl -g run_tests -t halt
```

Consultas rápidas desde la consola:

```prolog
?- [src/main].
?- api:diagnosticar('je suis 25 ans', R).
?- detector:detectar('je suis 25 ans', E).
?- corrector:corregir(edad, 'je suis 25 ans', C).
```

## Licencia

MIT
