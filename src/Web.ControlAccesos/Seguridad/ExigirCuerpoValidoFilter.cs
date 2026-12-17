using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace Web.ControlAccesos.Seguridad;

/// <summary>
/// Filtro global: si una acción espera un cuerpo JSON ([FromBody]) y llega vacío o mal formado,
/// responde 400 con un mensaje genérico en lugar de dejar que el controlador falle con un 500.
/// </summary>
public sealed class ExigirCuerpoValidoFilter : IActionFilter
{
    public void OnActionExecuting(ActionExecutingContext context)
    {
        foreach (var p in context.ActionDescriptor.Parameters)
        {
            if (p.BindingInfo?.BindingSource != BindingSource.Body) continue;
            if (context.ActionArguments.TryGetValue(p.Name, out var valor) && valor is not null) continue;
            context.Result = new JsonResult(new { success = false, message = "La solicitud no tiene el formato esperado.", errors = Array.Empty<string>() })
            { StatusCode = StatusCodes.Status400BadRequest };
            return;
        }
    }

    public void OnActionExecuted(ActionExecutedContext context) { }
}
