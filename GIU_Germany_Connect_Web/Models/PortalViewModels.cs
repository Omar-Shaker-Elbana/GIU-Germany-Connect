using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIU_Germany_Connect_Web.Models;

// A generic query result (column names + rows) used by the portal pages that simply display a
// stored function's output.
public class ResultSet
{
    public List<string> Columns { get; } = new();
    public List<object?[]> Rows { get; } = new();

    public bool IsEmpty => Rows.Count == 0;

    public int IndexOf(string column) =>
        Columns.FindIndex(c => string.Equals(c, column, StringComparison.OrdinalIgnoreCase));

    public object? Get(object?[] row, string column)
    {
        var i = IndexOf(column);
        return i < 0 ? null : row[i];
    }

    public string Text(object?[] row, string column) => Get(row, column)?.ToString() ?? "";
}

// One input of a generated form.
public record FormField(
    string Name,
    string Label,
    string Type = "text",            // text | textarea | number | date | time | select | email
    IEnumerable<SelectListItem>? Options = null,
    bool Required = true,
    string? Placeholder = null,
    string? Value = null,
    int MaxLength = 0,
    string? Help = null,
    string? Min = null,
    string? Max = null,
    string? Step = null,
    string Col = "col-md-6");

// Describes a small POST form; rendered by the _Form partial.
public class FormSpec
{
    public string Title { get; set; } = "";
    public string? Description { get; set; }
    public string Controller { get; set; } = "";
    public string Action { get; set; } = "";
    public string Submit { get; set; } = "Save";
    public Dictionary<string, string> Hidden { get; } = new();
    public List<FormField> Fields { get; } = new();
}
