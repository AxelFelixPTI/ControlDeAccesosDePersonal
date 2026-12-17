// ============================================================
// D-251. Servicio en segundo plano del vencimiento de solicitudes. Cada minuto dispara
// ERP_CAF_SOLICITUD_VENCER: las solicitudes que nadie aprobó ni rechazó a tiempo pasan a VENCIDA.
// La rutina es idempotente y decide por la hora de corte (parámetro SOLICITUD_HORA_CORTE_VENCIMIENTO);
// este servicio solo la dispara. Un fallo de una vuelta se registra y se reintenta en la siguiente;
// nunca detiene el servicio. El usuario 0 es «el sistema».
// (Mudanza: antes era CierreProveedorWorker y también cerraba el día de proveedores; esa parte salió.)
// ============================================================

using Application.Contracts.ControlAccesos;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Infrastructure.ExternalServices.ControlAccesos;

public sealed class VencimientoWorker : BackgroundService
{
    private static readonly TimeSpan Espera = TimeSpan.FromMinutes(1);
    private const long UsuarioSistema = 0;

    private readonly IServiceProvider _sp;
    private readonly ILogger<VencimientoWorker> _log;

    public VencimientoWorker(IServiceProvider sp, ILogger<VencimientoWorker> log)
    {
        _sp = sp;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _log.LogInformation("Vencimiento de solicitudes activo (cada {M} min).", Espera.TotalMinutes);
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var ambito = _sp.CreateScope();
                var sol = ambito.ServiceProvider.GetRequiredService<ISrv_Solicitud>();
                var v = await sol.VencerAsync(UsuarioSistema, stoppingToken);
                if (v.Success && v.Data > 0) _log.LogInformation("Solicitudes vencidas por falta de decisión: {N}.", v.Data);
                else if (!v.Success) _log.LogError("Vencimiento de solicitudes falló: {M}", v.Message);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested) { break; }
            catch (Exception ex) { _log.LogError(ex, "Falló una vuelta del vencimiento; se reintenta."); }

            try { await Task.Delay(Espera, stoppingToken); }
            catch (OperationCanceledException) { break; }
        }
    }
}
