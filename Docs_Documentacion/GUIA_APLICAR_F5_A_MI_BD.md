# Guía: llevar F5a + F5b a una base existente (ej. `accesos_piloto_v14`)

Todo en PowerShell, desde la carpeta raíz del repositorio. **Una sola vez por base.**

## 0. Respaldo (recomendado)
```powershell
pg_dump -h localhost -U postgres -Fc -f "$env:USERPROFILE\Desktop\accesos_piloto_v14_antes_F5.dump" accesos_piloto_v14
```

## 1. Scripts `NN_` pendientes (en orden; son idempotentes)
Corra solo los que su base aún no tiene (04 ya está si hizo F5a):
```powershell
$bd = "Docs_Modulos\HITO_00_01_Base_y_Catalogos_2026-10-09\00_BD"
foreach ($n in "04_F5A_SEDES_MODO_ORIGEN","05_F5B_VISITANTE_INTERNO","06_SEED_DEMO_PERSONAL_SEDES","07_F5B_RESPONSABLE_MANUAL") {
  psql -h localhost -U postgres -d accesos_piloto_v14 -v ON_ERROR_STOP=1 -f "$bd\$n.sql"
}
```
`06` es solo de demostración (personal ficticio de Magdalena): omítalo si no lo quiere.

## 2. Rutinas
```powershell
.\restaurar_bd.ps1 -Database accesos_piloto_v14 -SoloRutinas
```

## 3. Aplicación
Detener la app, recompilar (`dotnet build`), volver a iniciar (F5) y **Ctrl+F5** en el navegador.

## 4. Recorrido a probar
1. Personal: crear alguien de Magdalena con sede principal MAG; ver la columna Sedes.
2. Nueva solicitud «Personal interno visitante»: empresa por selector, responsable de la sede (o a mano), agregar trabajadores, revisar el paso 3.
3. Coordinación: abrir la solicitud (ficha del responsable y de cada persona) y aprobar.
4. Control de accesos (Vigilancia): ver al trabajador con su ficha y registrar ingreso/salida.
