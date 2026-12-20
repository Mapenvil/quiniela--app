# Mi Quiniela — Documento maestro del proyecto

> Última actualización: 20 de diciembre de 2026
> Mantener este documento al día cada vez que se tome una decisión o se termine una fase.

---

## 1. Qué es y a dónde va

**Mi Quiniela en directo** es una app web para seguir La Quiniela: aciertos al momento, probabilidades de premio con cuotas reales, marcadores en directo e historial de jornadas.

- **Fase actual:** uso personal (Manuel), con cuenta propia y datos en la nube.
- **Objetivo final:** app móvil pública que pueda usar cualquier quinielista.

---

## 2. Dónde vive todo

| Pieza | Dónde | Para qué |
|---|---|---|
| Código local | `Escritorio/Mi_Quiniela` (VS Code) | Aquí se edita |
| Repositorio | https://github.com/Mapenvil/quiniela--app (público, rama `main`) | Copia segura + historial de cambios |
| Web publicada | https://mapenvil.github.io/quiniela--app/ (GitHub Pages, desde `main` / root) | Uso de la app, instalable en móvil y PC |
| Base de datos | Supabase, proyecto `Quiniela` (organización Mapenvil, plan Free, región Frankfurt) | Cuentas, jornadas, quinielas e historial |
| Perfil GitHub | https://github.com/Mapenvil (repo `Mapenvil` = README de perfil) | Presentación |

**Flujo de trabajo:** editar → *Commit* → *Sync Changes* (push) → la web se actualiza sola en 1–2 min.
Si el navegador muestra una versión vieja: `Ctrl+F5` o añadir `?v=N` a la URL. GitHub Pages cachea ~10 min.
Claude tiene GitHub conectado con permiso de escritura solo sobre `quiniela--app`, así que también puede subir cambios.

**Versión antigua:** la de claude.ai (`claude.ai/artifact/...`) está abandonada. Solo se usa la de GitHub Pages.

**Desde qué ordenador:** Manuel trabaja con Claude desde el ordenador del trabajo o desde el personal (a veces bloquean Claude en el del trabajo unos días). Desde el personal no hace falta carpeta local: Claude edita el repo directamente. Si se edita en local, hacer antes *Pull*. Claude no llega a Supabase desde su espacio en la nube (dominio no permitido): SQL, secretos y deploys de funciones los hace Manuel en el panel.

**Función del directo en Supabase:** se llama **`swift-endpoint`** (nombre que puso Supabase al crearla desde el editor), no `directo`. El código está en `supabase/functions/directo/index.ts`; para desplegar: Edge Functions → swift-endpoint → Code → pegar → Deploy → Deploy updates. El temporizador `directo-cada-minuto` llama a `.../functions/v1/swift-endpoint`.

**Supabase:** la *Project URL* y la clave *publishable* están en `index.html` (son públicas por diseño; la seguridad la dan las políticas RLS). La clave *secret*, la contraseña de la base de datos y la clave de API-Football **nunca** se comparten ni se suben al repo.

---

## 3. Estructura del código

```
Mi_Quiniela/
├── index.html        ← toda la app (HTML + CSS + JS en un solo archivo)
├── README.md
├── docs/
│   └── PROYECTO.md   ← este documento
└── supabase/
    ├── schema.sql    ← tablas y políticas de seguridad
    ├── borrador.sql  ← tabla de la jornada en curso sincronizada
    ├── directo.sql   ← tabla del directo, control de consumo y temporizador
    └── functions/directo/index.ts  ← función que consulta API-Football (desplegada como swift-endpoint)
```

- **Dependencias:** solo `supabase-js` v2, cargado por CDN (jsdelivr).
- **Sin sesión:** los datos se guardan en el `localStorage` del navegador (clave `quiniela-casera-v3`), como siempre. Copia de seguridad con *Copiar datos* / *Importar* (JSON); importar **sustituye** todo.
- **Con sesión:** el historial se lee de Supabase y «Cerrar jornada y guardar» escribe en la nube. La jornada en curso (la que se está rellenando) se sincroniza entre dispositivos como borrador: se sube ~1,5 s después de cada cambio y se compara la fecha de última edición al entrar y al volver a la pestaña (gana la más reciente).
- **Precio apuesta:** 0,75 €.

---

## 4. Funciones que ya tiene

**Jornada en curso**
- 14 partidos + Pleno al 15, con equipos, horario, signos propios (simples, dobles y triples) y estado (Pendiente / En juego / Final).
- Marcador con botones +/− y minuto. El signo se calcula del marcador.
- Partidos en juego resaltados en rojo con punto parpadeante y franja «En juego ahora» arriba.
- Resumen: aciertos actuales, seguros, máximo posible, esperado.
- Probabilidad de 10, 11, 12, 13, 14 y pleno (cálculo exacto por programación dinámica).
- «Qué te tiene que salir»: partidos pendientes ordenados por dificultad.
- Columnas premiadas si la jornada acabara ya y en el mejor caso, y coste de las apuestas.
- Probabilidades: cuotas o % por partido (se normalizan), o *modo historial* (tu % real de acierto en fijos y dobles).
- «La gente apostó»: % de LAE por partido.
- Modo Editar / Directo. Diseño minimalista azul y gris, tema claro u oscuro según el móvil.

**Cuenta**
- Barra «☁️ Sin sesión · Entrar» arriba. Login y registro con email y contraseña (Supabase Auth). Confirmación por correo.

**Historial**
- Estadísticas: jornadas, media, mejor, % de 10+, acierto en fijos y dobles, distribución de aciertos.
- Cada jornada se despliega: partido a partido con marcador, tus signos (azul), lo que salió (recuadro), ✅/❌, pleno, columnas premiadas y premio cobrado.
- Con sesión se carga de Supabase; «Borrar» elimina tu quiniela de la nube.
- **Premio automático:** se calcula con tus signos y el escrutinio de la jornada (columnas con 10 a 14 aciertos × euros de cada categoría; 14 + pleno acertado cuenta como categoría 15). Si falta la categoría necesaria en el escrutinio, se muestra el premio guardado con el aviso «sin escrutinio completo».
- **Balance:** gastado, ganado y saldo acumulados arriba del historial.

**Jornadas registradas** (aciertos = mejor columna; todas están ya en Supabase)
| Jornada | Fecha | Aciertos | Premio | Gasto |
|---|---|---|---|---|
| J18 | 1 nov 2026 | 11 | 2,94 € (1 col. de 11) | 18 € |
| J20 | 8 nov 2026 | 7 | 0 € | 18 € |
| J23 | 22 nov 2026 | 10 (3 columnas) | 0 € (a confirmar: falta la línea de 10 aciertos del escrutinio) | 9 € |
| J24 | 29 nov 2026 | 10 (1 columna) | 1,85 € | 9 € |
| J25 | 6 dic 2026 | 7 | 0 € | 9 € |
| J26 | 13 dic 2026 | 9 | 0 € | 9 € |

**Balance acumulado:** gastado 72 € · ganado 4,79 € · saldo −67,21 €.

**Jornada en curso: J27 (20 dic 2026)** — cargada como borrador (importada desde el resguardo). 18 apuestas (2 triples: Valencia-Espanyol y Burgos-Girona; 1 doble: Sabadell-Las Palmas 1X) = 13,50 €. Pleno: Athletic-Betis 1-1. Marcadores a mano (el directo automático está parado). Sin cuotas ni horarios. Al acabar: «Cerrar jornada y guardar» y cargar su escrutinio.

**Notas del historial**
- J22 (15 nov) no está registrada: no hay resguardo. Se deja así.
- Desde J23 las quinielas son de 12 apuestas (1 triple + 2 dobles) y 9 €, con pleno al 15. La J27 es de 18 apuestas y 13,50 €.
- Las jornadas cargadas por SQL no vacían el borrador: si al abrir sale una jornada vieja a medias, comprobar que está en el historial y pulsar «Nueva jornada» (dos veces). **No** pulsar «Cerrar jornada y guardar» con una jornada ya guardada (se duplicaría).
- Faltan los escrutinios de J18 y J20, y los marcadores de algunos partidos (J20 10-14, J24 1-3, J25 1-4, J26 1-9): solo se conoce el signo.

---

## 5. Arquitectura

```
API-Football ──► Supabase (BD + servidor) ──► App (web ahora, móvil después)
 (pendiente)     · proceso programado consulta       · se actualiza sola en tiempo real
                   la API y guarda marcadores        · cuentas de usuario  ✅
                 · tablas: jornadas, partidos,       · datos sincronizados móvil/PC  ✅ (historial)
                   quinielas, premios  ✅
```

**Principio clave:** la app nunca llama a la API de fútbol. Un único proceso en el servidor consulta y guarda, y Supabase Realtime avisa a todas las apps. La clave de la API queda oculta y el consumo no depende del número de usuarios.

**Tablas (Supabase, esquema `public`):**
| Tabla | Contenido | Quién lee / escribe |
|---|---|---|
| `jornadas` | número, fecha, estado, recaudación, bote | lectura pública; escribe solo la cuenta del dueño (provisional) |
| `partidos` | 14 partidos + pleno (posición 15): equipos, goles, signo, cuotas, % LAE | ídem |
| `escrutinio` | acertantes y euros por categoría (10 a 15 aciertos) | lectura pública; carga manual por SQL |
| `quinielas` | de cada usuario: jornada, apuestas, coste, pleno jugado, pleno acertado, premio | solo su dueño (RLS) |
| `quiniela_signos` | signos jugados en cada partido (1 a 3) | solo su dueño (RLS) |
| `borrador` | jornada en curso de cada usuario (JSON) y fecha de última edición | solo su dueño (RLS) |

**Seguridad:** RLS activado en todas las tablas. Los datos oficiales son de lectura pública. Las quinielas solo las ve y modifica su dueño. La escritura de jornadas/partidos desde la app está limitada a la cuenta del dueño mientras no exista el proceso automático (Fases 2 y 3); entonces esa política se retira y escribirá solo el servidor.

| Pieza | Elección | Coste | Notas |
|---|---|---|---|
| Base de datos / usuarios / tiempo real | **Supabase** (PostgreSQL) | Gratis → Pro 25 $/mes al lanzar | El gratis se pausa tras 7 días sin actividad. 500 MB, 50k usuarios/mes |
| Resultados en directo | **API-Football** (api-sports.io) | Gratis 100 consultas/día → desde 19 $/mes | Cubre Primera, Segunda y Liga F. Revisar licencia para uso comercial |
| Partidos de cada jornada y % LAE | Tarea programada semanal de Claude (inicio) | — | Para la versión pública hará falta una fuente estable |
| Hosting | GitHub Pages (ahora) | Gratis | Se decide al final |

Descartado: Flashscore (no tiene API pública y el scraping incumple sus condiciones) y football-data.org (el plan gratis no incluye Segunda ni Liga F y no da directo).

---

## 6. Hoja de ruta

- [x] **Fase 0 — App casera:** seguimiento, probabilidades, directo manual, historial desplegable, tema oscuro
- [x] **Fase 0.5 — Infraestructura:** Git + GitHub + GitHub Pages
- [x] **Fase 1 — Base de datos y usuarios:**
  - [x] Proyecto Supabase y tablas con seguridad
  - [x] Login con email y contraseña
  - [x] Historial migrado a la nube (J18, J20, J23–J26) y guardado de jornadas nuevas
  - [x] Premio de cada jornada calculado solo con el escrutinio, y balance gastado/ganado/saldo
  - [x] Jornada en curso sincronizada entre dispositivos (tabla `borrador`)
  - [x] Registro de nuevos usuarios cerrado mientras la app sea personal (reabrir en el lanzamiento)
- [x] **Fase 1.5 — Rediseño visual (16 dic 2026):** estilo limpio y minimalista, azul y gris con bordes; tema claro/oscuro automático según el móvil; tipografía Geist; el número de aciertos como protagonista y una franja de 14 barras con el estado de cada partido. Funcionalidad intacta.
- [ ] **Fase 2 — Directo automático:** proceso que consulta API-Football y la app actualizándose sola. Código hecho y clave puesta, pero **falló el 20 dic** (ver decisiones) y el temporizador está **parado** hasta verificarlo.
- [ ] **Fase 3 — Jornada automática:** cada semana se cargan partidos, horarios, probabilidades y % LAE, y se cierran resultados
- [ ] **Fase 4 — Mejoras de usuario:** balance gastado/ganado, dónde fallas, comparar contra el favorito, signos sobreapostados, optimizador por presupuesto, pegar el resguardo
- [ ] **Fase 5 — Lanzamiento:** dominio propio, app móvil en tiendas, planes de pago, revisión legal de datos

---

## 7. Próximos pasos

**Prioridad absoluta (21 dic 2026):**
1. **Arreglar el directo automático.** Con el plan de API-Football ya renovado (01:00 hora española):
   - En Supabase → Edge Functions → swift-endpoint → **Test** → *Send request*. Si responde `"accion":"pausa tras error"`, `"nada que seguir"` o `"esperando"`, está el código nuevo; si vuelve a llamar a la API con `"log":[]`, el código desplegado no es el del repo → volver a desplegar y comprobar la hora del despliegue en Overview.
   - Si hace falta, `notify pgrst, 'reload schema';` (columnas nuevas de `directo_meta`).
   - Borrar la marca manual del 20 dic: `update directo_meta set error = null, error_en = null where id = 1;`
   - Reactivar el temporizador: `select cron.alter_job((select jobid from cron.job where jobname = 'directo-cada-minuto'), active := true);`
   - Tras el primer intento, revisar `directo_meta.error` y la tabla `directo`. Comprobar que el plan gratis da datos de la temporada actual (posible causa del primer error).
2. **Diseño:** seguir con el diseño de la app (concretar qué cambiar).

**Opcional:**
- Confirmar el premio de J23 en el escrutinio (línea de 10 aciertos).
- Escrutinios de J18 y J20.

---

## 8. Decisiones y notas

- 2026-11-01: app de un solo archivo HTML, sin frameworks, para empezar rápido.
- 2026-11-01: repo público (necesario para GitHub Pages gratis). En el código no hay datos personales.
- 2026-11-01: proyecto personal en cuenta GitHub personal, no en cuentas de empresa.
- 2026-11-12: Supabase como base de datos y API-Football para directo.
- 2026-11-17: el contexto del proyecto se mantiene en este documento y en un proyecto de Claude «Mi Quiniela».
- 2026-12-15: historial puesto al día hasta J26 con los resguardos y escrutinios de Manuel. J22 (15 nov) se deja sin registrar.
- 2026-12-15: Supabase montado (región Frankfurt, plan Free): tablas, RLS, login con email y contraseña, historial leído y guardado en la nube. Datos oficiales de jornada compartidos y de solo lectura; quinielas privadas por usuario.
- 2026-12-15: el diseño nuevo se deja para después del login y la nube. Los archivos SQL con datos personales (quinielas, email) no se suben al repo público; solo `supabase/schema.sql`.
- 2026-12-15: GitHub conectado a Claude (app de Claude instalada solo en `quiniela--app`).
- 2026-12-16: el premio no se edita a mano: se calcula con el escrutinio. Hay que cargar el escrutinio de cada jornada (hoy por SQL desde capturas; a futuro automático). Faltan escrutinios de J18 y J20 y las líneas de 10 y 11 aciertos de J23.
- 2026-12-16: la jornada en curso se guarda como borrador JSON por usuario (no en las tablas oficiales), porque lleva datos propios (cuotas, signos, estados). Gana la edición más reciente.
- 2026-12-16: rediseño visual (Fase 1.5): azul eléctrico y gris, bordes finos, claro/oscuro automático, número de aciertos grande y franja de 14 barras con el estado de cada partido.
- 2026-12-16: directo automático (Fase 2): función `directo` en Supabase + temporizador cada minuto; consulta API-Football solo con partidos en juego (intervalo ~5,5 min y tope 95/día por el plan gratis) y guarda en la tabla `directo`. La app la lee cada 45 s y enlaza por nombre de equipo (los no enlazados siguen manuales). El pleno al 15 también se enlaza por equipos: muestra el marcador y, al acabar, se marca acertado/fallado comparando con tu pronóstico (0, 1, 2 o M). Clave en el secreto `APIFOOTBALL_KEY`.
- 2026-12-20: **fallo del directo.** La función, al fallar una consulta, no la contaba ni guardaba nada y reintentaba cada minuto: agotó las 100 consultas diarias de API-Football (la tabla `directo` quedó vacía y la app mostraba «aún no hay partidos cargados»). Arreglo en el repo (commit 7cac1e4): las consultas cuentan aunque fallen, tras un error espera 30 min, y con el plan agotado no reintenta hasta el día siguiente. Columnas nuevas en `directo_meta`: `calendario`, `error`, `error_en`. El despliegue del código nuevo en `swift-endpoint` no se pudo confirmar ese día; el temporizador se dejó **parado** y `directo_meta` marcada a mano como agotada (95 llamadas).
- 2026-12-20: para diagnosticar, consultar en el SQL Editor `directo_meta`, el número de filas de `directo`, `cron.job` y las últimas respuestas en `net._http_response`.
