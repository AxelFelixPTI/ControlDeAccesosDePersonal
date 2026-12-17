// D-288: archivos en Google Drive (guardado, lectura y traslado desde la base).

using Application.DTOs.ControlAccesos;
using Shared.Results;

namespace Application.Contracts.ControlAccesos;

public interface ISrv_Archivo
{
    /// <summary>true si el sistema está configurado para guardar en Google Drive.</summary>
    bool DriveActivo { get; }

    /// <summary>
    /// Intenta pasar un archivo ya guardado en la base a Drive y lo marca (lo llama el proceso en segundo plano, D-318); si falla, registra el intento y el motivo. Nunca lanza excepción: devuelve true si quedó en
    /// Drive y false si no (Drive apagado o con error; el archivo sigue a salvo en la base).
    /// </summary>
    Task<bool> PasarADriveAsync(string origen, long id, CarpetaDestino carpeta, string nombreEnDrive, string tipoContenido, byte[] contenido, long usuarioId, CancellationToken ct = default);

    /// <summary>Carpeta de Drive de los adjuntos de una solicitud: «Adjuntos/SOL-00512 - EMPRESA - Tipo - fecha o intervalo». Nunca lanza excepción.</summary>
    Task<CarpetaDestino> CarpetaAdjuntoAsync(long solicitudId, CancellationToken ct = default);

    /// <summary>Carpeta de Drive de los documentos de ingreso de un día: «DocumentosIngreso/2026-12-04».</summary>
    CarpetaDestino CarpetaDocumentoIngreso(DateTime fecha);

    /// <summary>Contenido de un archivo: el de la base si lo trae; si está en Drive, lo lee de Drive. Lanza excepción si Drive no responde.</summary>
    Task<byte[]> LeerAsync(string almacen, string? driveArchivoId, byte[] contenidoBd, CancellationToken ct = default);

    Task<Result<List<Dto_Archivo_Resumen>>> ResumenAsync(long usuarioId, CancellationToken ct = default);

    /// <summary>
    /// Traslada a Drive hasta <paramref name="maximo"/> archivos que siguen en la base (administradores o el sistema, usuario 0).
    /// respetarEspera = true (proceso en segundo plano): salta los que fallaron hace poco y no espera si ya hay un traslado en curso.
    /// </summary>
    Task<Result<Dto_Archivo_Traslado>> TrasladarAsync(long usuarioId, int maximo, bool respetarEspera, CancellationToken ct = default);
}
