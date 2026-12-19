# Gar-Gar Punto de Venta: Supabase + Netlify

Es el mismo sistema que usas en Claude: caja, promociones por día, turnos y corte, Rappi y DiDi, inventario por recetas, panel de ventas y regalías por sucursal. Ahora guarda todo en **Supabase** (la misma base de datos del programa Gar-Gar Recompensas) y cada venta genera el código de Recompensas que se imprime en el ticket.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | El sistema completo, con las fotos y el logo |
| `config.js` | Dirección de Supabase, llave pública y dominio de Recompensas (ya viene lleno) |
| `datos-iniciales.json` | Tu menú, precios, promociones, las 10 sucursales y tu usuario de dueño |
| `supabase/pos.sql` | Tablas del POS (ya están creadas en Supabase; sirve de respaldo) |
| `netlify.toml` | Configuración de Netlify |

## Cómo funciona la seguridad

1. **Sesión de la caja (una vez por equipo):** cada computadora o tablet de caja entra con un correo y una contraseña de Supabase. Sin esa sesión no se ve ningún dato.
2. **PIN de cada persona:** ya dentro, cada cajero, encargado o dueño entra con su PIN, igual que antes.
3. **Lista del personal:** solo los correos dados de alta en la tabla `pos_staff` pueden usar el POS, aunque alguien logre crear una cuenta.
4. La clave de caja de Recompensas (`pos_key`) **no** va en la página: la base la usa por dentro.

## Paso 1. Crear las cuentas de caja en Supabase (10 min)

1. En Supabase ve a **Authentication → Sign In / Providers** y **desactiva "Allow new users to sign up"** (nadie se puede registrar solo).
2. Ve a **Authentication → Users → Add user → Create new user**. Crea uno por caja, por ejemplo `caja.matriz@gargarfrappe.com`, con una contraseña segura, y marca **Auto Confirm User**.
3. Autoriza esos correos en **SQL Editor** (cambia los correos por los tuyos, en minúsculas):

```sql
insert into pos_staff (email, nota) values
  ('caja.matriz@gargarfrappe.com', 'Caja Matriz Forjadores'),
  ('oficina@gargarfrappe.com',     'Oficina central / dueño')
on conflict (email) do nothing;
```

Para quitarle el acceso a una caja: `delete from pos_staff where email = 'correo@...';`

## Paso 2. Subir a GitHub y Netlify

1. Sube esta carpeta a un repositorio **privado** `gargar-pos` en GitHub.
2. En https://app.netlify.com → **Add new site → Import from Git → gargar-pos**. No hay comando de build; la carpeta de publicación es la raíz (ya está en `netlify.toml`). Deploy.
   - También funciona **Deploy manually** arrastrando la carpeta.
3. Dominio: en Netlify → **Domain management → Add domain** `pos.gargarfrappe.com`, y en el DNS un registro **CNAME** `pos` → `gargar-pos.netlify.app`.

## Paso 3. Primer uso

1. Abre la dirección del POS y entra con el correo y la contraseña de la caja.
2. Como la base está vacía aparece **Cargar datos iniciales**: dale clic una sola vez (carga el menú, las sucursales y el usuario del dueño).
3. Entra con **Oficina central (dueño)** y el PIN **1234**. **Cámbialo de inmediato** en **Sucursales y usuarios**, y da de alta a cada franquiciatario y cajero con su PIN.

## Recompensas en la caja

- En la pantalla de cobro hay un campo opcional **WhatsApp del cliente**. Si el cliente ya está registrado, los puntos se le suman solos y el ticket muestra su saldo.
- Si no, el ticket trae al pie el link y el código de 7 letras: `recompensas.gargarfrappe.com/t/CÓDIGO`.
- Si no hay internet, la venta **se guarda igual**; el código se genera solo al reconectar y se ve después en **Turno y corte → Ver**.
- El nombre de la sucursal que se manda a Recompensas es el nombre de la sucursal en el POS.

## Qué cambió respecto a la versión de Firebase

- Ya no usa Firebase: todo vive en Supabase, protegido por sesión y por la lista `pos_staff`.
- Los PIN ya no son visibles para quien no tenga la sesión de una caja autorizada.
- El turno se respalda en el navegador: si se va el internet a media venta, al volver se sube lo que faltaba.

## Costos

El plan gratuito de Supabase y el de Netlify alcanzan de sobra para empezar con varias sucursales.
