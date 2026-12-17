// ============================================================
// D-318: sube a Google Drive, en segundo plano, los archivos que quedaron guardados en la base (adjuntos de solicitud y documentos de ingreso).
// Así la pantalla del usuario no espera a Drive: el archivo se guarda en la base y este servicio lo pasa a Drive cada pocos segundos.
// Si Drive falla, el archivo queda en la base con su intento y su motivo, y se reintenta solo con una espera creciente (30 s por intento, hasta 5 min).
// Un fallo de una vuelta (base caída, Drive caído) se registra y se reintenta en la siguiente; nunca detiene el servicio.
// Si Archivos:Modo no es GoogleDrive, el servicio no hace nada.
// ============================================================

using Application.Contracts.ControlAccesos;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Infrastructure.ExternalServices.ControlAccesos;

public sealed class DriveWorker : BackgroundService
{
    private const int SegundosEntreVueltas = 5;
    private const int MaximoPorVuelta = 20;
    private const long UsuarioSistema = 0;

    private readonly IServiceProvider _sp;
    private readonly ILogger<DriveWorker> _log;

    public DriveWorker(IServiceProvider sp, ILogger<DriveWorker> log) { _sp = sp; _log = log; }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using (var prueba = _sp.CreateScope())
        {
            if (!prueba.ServiceProvider.GetRequiredService<ISrv_Archivo>().DriveActivo)
            {
                _log.LogInformation("Subida de archivos a Drive en segundo plano: apagada (Archivos:Modo no es GoogleDrive).");
                return;
            }
        }
        _log.LogInformation("Subida de archivos a Drive en segundo plano: activa (cada {S} s).", SegundosEntreVueltas);
        var espera = TimeSpan.FromSeconds(SegundosEntreVueltas);
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var ambito = _sp.CreateScope();
                var r = await ambito.ServiceProvider.GetRequiredService<ISrv_Archivo>()
                    .TrasladarAsync(UsuarioSistema, MaximoPorVuelta, respetarEspera: true, stoppingToken).ConfigureAwait(false);
                if (r.Success && r.Data is not null && (r.Data.Trasladados > 0 || r.Data.Fallidos > 0))
                    _log.LogInformation("Drive en segundo plano: {T} subido(s), {F} con error (se reintentará).", r.Data.Trasladados, r.Data.Fallidos);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested) { break; }
            catch (Exception ex) { _log.LogError(ex, "Falló una vuelta de la subida a Drive; se reintenta."); }

            try { await Task.Delay(espera, stoppingToken).ConfigureAwait(false); }
            catch (OperationCanceledException) { break; }
        }
    }
}
