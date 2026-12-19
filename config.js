// Conexión del POS con Supabase (Gar-Gar).
// La llave "publishable" es pública por diseño: la seguridad la dan el inicio de sesión de cada caja
// y las reglas (RLS) de la base. NUNCA pongas aquí la llave service_role ni la clave de caja (pos_key).
window.SUPABASE_URL = "https://eyynbgenvjrtpfoxzntj.supabase.co";
window.SUPABASE_KEY = "sb_publishable_merBp2VMdp1P0I8ggrTy5w_B0gywGog";

// Dominio del sitio de Recompensas que se imprime en el ticket.
// Mientras no esté listo el dominio, puedes usar "gargar-recompensas.netlify.app".
window.RECOMPENSAS_URL = "recompensas.gargarfrappe.com";
