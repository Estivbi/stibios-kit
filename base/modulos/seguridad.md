## Revisión de seguridad

- Cualquier ticket que toque autenticación, datos personales, secretos o acciones externas pasa por el verificador `seguridad` (subagente, con contexto limpio) antes de abrir la PR.
- Los hallazgos bloqueantes se corrigen antes del merge; los importantes se registran como tickets nuevos si no se corrigen en la misma rama.
