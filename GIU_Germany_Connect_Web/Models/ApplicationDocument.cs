using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class ApplicationDocument
{
    public int AppId { get; set; }

    public string DocType { get; set; } = null!;

    public string? FileRef { get; set; }

    public DateOnly? UploadDate { get; set; }

    public virtual Application App { get; set; } = null!;
}
