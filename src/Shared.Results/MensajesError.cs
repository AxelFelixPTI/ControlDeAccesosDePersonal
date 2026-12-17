namespace Shared.Results;

/// <summary>
/// Textos de error que sí pueden llegar al usuario. El detalle técnico de una excepción no se muestra: queda en el
/// registro del servidor (EjecutorSp registra cada excepción de base de datos con el nombre del procedimiento).
/// </summary>
public static class MensajesError
{
    public const string Inesperado = "Ocurrió un error inesperado. Inténtelo de nuevo; si continúa, avise al administrador.";
}
