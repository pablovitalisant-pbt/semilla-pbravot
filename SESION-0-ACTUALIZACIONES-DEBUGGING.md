# Actualizaciones al Template de Sesión 0
> Tres cambios puntuales. Incorporar al documento principal de workflow PBT-IA.

---

## Cambio 1 — CLAUDE.md del proyecto

Agregar esta sección al final del CLAUDE.md que genera la Sesión 0:

```markdown
## Debugging
Protocolo: PBT-IA-DEBUGGING.md (en ~/.claude/ o raíz del proyecto)
Se activa con: "hay un bug", "se rompió", "dejó de funcionar", "sigue pasando"
Registro de bugs resueltos: BUGS.md en la raíz del proyecto
```

---

## Cambio 2 — PRD.md

Agregar esta sección al final del PRD.md que genera la Sesión 0:

```markdown
## Zonas de riesgo conocidas

> Esta sección se llena durante el desarrollo, no en Sesión 0.
> Cada bug resuelto en BUGS.md que revele una zona frágil del proyecto
> debe tener una entrada aquí.

| Archivo / módulo | Riesgo | Qué no tocar sin revisar |
|-----------------|--------|--------------------------|
| (vacío al inicio) | | |
```

---

## Cambio 3 — Script PowerShell

Agregar la creación de `BUGS.md` vacío junto con la estructura de carpetas.
Ubicar después de la creación de los demás archivos, antes del git init.

```powershell
# Crear BUGS.md vacio
$bugsContent = @"
# BUGS

Registro de bugs resueltos. Una entrada por bug, completada en Fase 6 del protocolo PBT-IA-DEBUGGING.

## Formato de entrada

## [fecha] - [sintoma en una linea]
- Tipo: [A/B/C/D/E/F/G segun tabla de clasificacion]
- Causa raiz: [descripcion tecnica exacta]
- Fix aplicado: [que se cambio y donde]
- Zona fragil: [que no tocar sin revisar esto primero]
- Commit: [hash]

"@
Set-Content -Path "$projectPath\BUGS.md" -Value $bugsContent -Encoding UTF8
Write-Host "BUGS.md creado"
```

> CRITICO: no usar acentos ni caracteres especiales en el here-string de PowerShell.
> El contenido usa "sintoma", "raiz", "tecnica" sin tildes — es intencional.

---

## Resumen de impacto

| Artefacto | Cambia | Qué se agrega |
|-----------|--------|---------------|
| CLAUDE.md | Sí | Referencia al protocolo de debugging |
| PRD.md | Sí | Sección "Zonas de riesgo conocidas" vacía |
| Script PowerShell | Sí | Crea BUGS.md vacío en la raíz |
| CONTEXT-CLAUDE-CHAT.md | No | — |
