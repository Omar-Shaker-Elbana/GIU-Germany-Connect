namespace GIU_Germany_Connect_Web.Models;

public partial class SystemAdmin
{
    public int PersonId { get; set; }

    public virtual Person Person { get; set; } = null!;
}
