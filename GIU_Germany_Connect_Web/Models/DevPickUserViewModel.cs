namespace GIU_Germany_Connect_Web.Models;

public class DevPickUserViewModel
{
    public string? ReturnUrl { get; set; }
    public int? CurrentPersonId { get; set; }
    public string? CurrentRole { get; set; }
    public string? CurrentName { get; set; }

    public List<DevUserOption> Students { get; set; } = new();
    public List<DevUserOption> TopicProviders { get; set; } = new();
    public List<DevUserOption> Coordinators { get; set; } = new();
    public List<DevUserOption> Admins { get; set; } = new();
}

public class DevUserOption
{
    public int PersonId { get; set; }
    public string Label { get; set; } = string.Empty;
}