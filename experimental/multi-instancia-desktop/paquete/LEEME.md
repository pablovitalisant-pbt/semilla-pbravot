# Claude multi-instancia para Pablo

Estado al 27 de noviembre de 2026: PREPARADO, NO INSTALADO NI VALIDADO.

La sesion de trabajo permitio leer archivos, pero Get-AppxPackage devolvio Acceso denegado y el arranque del alias claude-desktop.exe fallo con El sistema no tiene acceso al archivo. El acceso a la interfaz de Windows tambien fallo: Managed execution requires a usable CODEX_CLI_PATH. No se crearon accesos en el escritorio, perfiles nuevos ni registros de protocolo en Windows. No se cambiaron las sesiones actuales.

## Hallazgos de tu PC

- Paquete registrado: Claude_6.28899.6.0_x64__pzs8sxrjxfjjc.
- Datos existentes: C:\Users\pablo\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc.
- La carpeta Roaming\Claude contiene una configuracion, pero no contiene el conjunto completo de datos de la cuenta.
- La carpeta Claude-Data tiene una advertencia del fabricante: no mover, renombrar ni borrar su contenido.
- No se inspeccionaron cookies, claves, tokens ni conversaciones.

## Revision de fuentes

1. https://github.com/fredless/claude-windows-multiprofile
   Commit fijado: 2ee03050185ace47581e9607341bd91cddd5ae9a.
   Se revisaron Setup, Launch-Claude, ClaudeOpenShim, Arm-ClaudeLogin, launch.vbs y Uninstall. Copias en audit/multiprofile, conservando la licencia MIT.
   El mecanismo es --user-data-dir. No modifica el ejecutable oficial y no necesita un servicio adicional. El launcher original no entrecomilla la ruta del perfil. El router original guarda el enlace completo de autenticacion en route.log, incluyendo informacion sensible que pueda contener. Setup supone que el perfil principal esta en Roaming\Claude: no coincide con los datos encontrados en tu PC. Uninstall incluye borrado recursivo opcional: no se utilizo.

2. https://github.com/Piwqust/claude-switcher
   Revision limitada a src/core.cpp, blob cff3455d59f0d4d2b1beadbcf35e3a0345e97846, y documentacion publicada. No es una auditoria completa del programa ni de sus binarios. Copia del archivo en audit/switcher.
   Detecta la ubicacion nueva Claude-Data. Abre perfiles secundarios con --user-data-dir. Elige el destino de enlaces segun la ventana visible de Claude situada mas arriba: eso depende del foco. Su funcion opcional de cuenta predeterminada de Claude Code accede a tokens segun la documentacion; esa funcion no se instalo ni se activo.

Las fuentes de terceros y la revision estatica no prueban compatibilidad con tu version. No se descargaron ni ejecutaron instaladores de terceros. La clonacion por git fallo por restricciones de red; los archivos se consultaron mediante GitHub.

## Adaptacion incluida

Scripts propios, preparados para ejecutar en tu sesion normal de Windows, sin permisos de administrador:

- Install.ps1: comprueba el paquete y crea el proyecto en Mis Documentos\claude-multi-instance. Guarda copias locales de config.json y claude_desktop_config.json si existen. No respalda las cookies ni el historial completo. No modifica los originales.
- Launch.ps1: Principal se abre sin --user-data-dir para conservar el comportamiento oficial. Cuenta2 y Cuenta3 usan carpetas diferentes, rutas entrecomilladas y CLAUDE_CONFIG_DIR independiente.
- Vigia.ps1: se inicia oculto con cada acceso; si Windows cierra las instancias secundarias al actualizar Claude Desktop, las reabre. Una sola copia (mutex), se detiene sola tras 30 minutos sin actividad, no usa tareas programadas ni arranque automatico y no registra enlaces ni datos de sesion.
- Route.ps1: destino elegido expresamente por el acceso Iniciar sesion, con caducidad de diez minutos y consumo de una sola vez. No guarda URLs ni tokens en un log. Rechaza comillas, saltos de linea y esquemas distintos de claude://.
- Remove-Shortcuts.ps1: elimina solo los accesos que siguen apuntando a esta instalacion, detiene el vigia y borra su estado y su registro. Conserva todos los datos.
- INSTALAR.cmd: punto de entrada de doble clic.

Los scripts no se actualizan automaticamente, no hacen llamadas de red propias y no descifran credenciales. Claude sigue comunicandose con sus servicios habituales. La separacion de perfiles no es una barrera de seguridad entre programas que corren con el mismo usuario de Windows.

## Instalacion pendiente

1. Extraer el ZIP completo en una carpeta normal de Windows y abrir INSTALAR.cmd. No ejecutar una copia aislada del CMD: necesita los archivos que lo acompanan.
2. El instalador dejara tres accesos para abrir perfiles y otros tres para iniciar sesion. Que existan accesos no demuestra que las tres instancias funcionen.
3. En Configuracion > Aplicaciones > Aplicaciones predeterminadas, buscar el protocolo CLAUDE y elegir el nuevo controlador Claude multi-instancia Pablo. Windows podria mostrar el nombre del host PowerShell. Si no aparece o es ambiguo, detenerse y revisar. El instalador registra una opcion; no fuerza UserChoice ni sustituye el controlador original de Claude.
4. Para iniciar sesion, usar el acceso Claude - Cuenta2 - Iniciar sesion y completar personalmente el login con la segunda cuenta. No iniciar dos autenticaciones en paralelo. Usar luego el acceso de Cuenta3 para la tercera cuenta. Para volver a autenticar la cuenta principal, usar su acceso Iniciar sesion.
5. Al terminar, usar los tres accesos normales. No necesitan comandos.

No compartir enlaces de autenticacion en el chat. Si un login no llega al perfil elegido, detenerse sin repetirlo a ciegas.

## Pruebas necesarias antes de darlo por terminado

Estas pruebas NO se pudieron ejecutar en esta sesion:

- Abrir Principal y comprobar que conserva cuenta y configuraciones.
- Abrir Cuenta2 y Cuenta3 al mismo tiempo, y comprobar que realmente aparecen tres procesos principales y tres ventanas independientes.
- Confirmar que los perfiles nuevos escriben en sus directorios, sin reutilizar el directorio principal.
- Iniciar sesion personalmente con tres cuentas distintas y comprobar en cada interfaz el correo correcto.
- Cerrar y reabrir cada perfil y verificar persistencia de sesiones.
- Comprobar las configuraciones MCP por separado. Los perfiles nuevos comienzan con mcpServers vacio, sin copiar claves. Los MCP que se necesiten deben configurarse y probarse en cada cuenta.
- Comprobar que cada acceso vuelve a su ventana correspondiente.
- Probar tras una actualizacion de Claude. El ejecutable se busca cada vez, pero cambios del fabricante pueden romper --user-data-dir. El icono del acceso puede requerir reinstalacion tras una actualizacion.

Cowork simultaneo no esta validado. CLAUDE_CONFIG_DIR no demuestra aislamiento completo de la VM ni de cada funcion de Cowork. Si la version instalada ignora --user-data-dir, detener la prueba: haria falta otra tecnica, por ejemplo usuarios de Windows separados o Sandboxie, con una nueva evaluacion de compatibilidad.

## Restauracion y mantenimiento

Para volver al comportamiento habitual, seleccionar Claude oficial como controlador del protocolo CLAUDE en Aplicaciones predeterminadas, cerrar las ventanas secundarias desde la aplicacion y ejecutar bin\Remove-Shortcuts.ps1. Ese script tambien detiene el vigia y borra su estado y su registro. Abrir Claude desde su acceso original. Se conservan los perfiles, los respaldos y el registro del controlador adicional, que queda sin seleccionar. No borrar Claude-Data.

No hay restauracion automatica de archivos de configuracion porque los originales no se editan. Los respaldos se crean durante la instalacion en backup\fecha-hora. Pueden contener claves MCP: conservarlos localmente y no compartirlos. Si habia accesos con los mismos nombres se guardan en el mismo respaldo; su restauracion es manual.

Las carpetas secundarias previstas son %APPDATA%\Claude-Pablo-Cuenta2 y Claude-Pablo-Cuenta3; las configuraciones de Code son %USERPROFILE%\.claude-pablo-cuenta2 y .claude-pablo-cuenta3. No borrar ninguna carpeta sin revisar primero que no contenga trabajo pendiente.

## Verificacion realizada

Revision estatica y comprobacion de sintaxis PowerShell de la adaptacion. Prueba original del constructor de argumentos ejecutada por separado; consultar VALIDACION.txt para el resultado real. Ninguna prueba de sintaxis equivale a una instalacion ni a una prueba de cuentas simultaneas.
