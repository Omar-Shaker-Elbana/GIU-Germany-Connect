using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Notification
{
    public int NotifId { get; set; }

    public string? Message { get; set; }

    public DateTime? Timestamp { get; set; }

    public string? Category { get; set; }

    public string? Urgency { get; set; }

    public string? ReadStatus { get; set; }

    public int? RecipientId { get; set; }

    public virtual Person? Recipient { get; set; }
}
