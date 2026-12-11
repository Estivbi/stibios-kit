## Infraestructura y CI

- La CI ejecuta lo mismo que se ejecuta en local: linter, tipos y tests. Una rama no se mergea con la CI en rojo.
- Todo cambio de infraestructura vive en `infra/` o `.github/`; si cambia una decisión previa, se documenta en un ADR.
- Antes de añadir un servicio de pago, se justifica por qué un plan gratuito o ya contratado no basta. Un VPS solo para procesos persistentes; sitios estáticos o simples, en hosting gratuito.
- Los secretos van en el gestor del proveedor; `.env.example` documenta los nombres.
