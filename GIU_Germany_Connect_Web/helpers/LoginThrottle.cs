namespace GIU_Germany_Connect_Web.Helpers;

// Simple in-memory brute-force protection for the login form (no schema change needed).
// A (IP + email) pair is locked after 5 failed attempts and an IP after 20, until 15 minutes
// have passed since the first failure in the window. State is lost when the app restarts.
public static class LoginThrottle
{
    private const int MaxFailuresPerAccount = 5;
    private const int MaxFailuresPerIp = 20;
    private static readonly TimeSpan Window = TimeSpan.FromMinutes(15);

    private static readonly object Sync = new();
    private static readonly Dictionary<string, (int Count, DateTime StartUtc)> Entries = new();

    private static string AccountKey(string ip, string email) => "a|" + ip + "|" + email.Trim().ToLowerInvariant();
    private static string IpKey(string ip) => "i|" + ip;

    public static bool IsLockedOut(string ip, string email, out TimeSpan retryAfter)
    {
        lock (Sync)
        {
            var now = DateTime.UtcNow;
            retryAfter = TimeSpan.Zero;

            foreach (var (key, limit) in new[] { (AccountKey(ip, email), MaxFailuresPerAccount), (IpKey(ip), MaxFailuresPerIp) })
            {
                if (!Entries.TryGetValue(key, out var entry)) continue;

                if (now - entry.StartUtc >= Window)
                {
                    Entries.Remove(key);
                    continue;
                }

                if (entry.Count >= limit)
                {
                    var remaining = entry.StartUtc + Window - now;
                    if (remaining > retryAfter) retryAfter = remaining;
                }
            }

            return retryAfter > TimeSpan.Zero;
        }
    }

    public static void RecordFailure(string ip, string email)
    {
        lock (Sync)
        {
            var now = DateTime.UtcNow;
            if (Entries.Count > 10000)
            {
                foreach (var stale in Entries.Where(e => now - e.Value.StartUtc >= Window).Select(e => e.Key).ToList())
                    Entries.Remove(stale);
            }

            Bump(AccountKey(ip, email), now);
            Bump(IpKey(ip), now);
        }
    }

    public static void Reset(string ip, string email)
    {
        lock (Sync)
        {
            Entries.Remove(AccountKey(ip, email));
        }
    }

    private static void Bump(string key, DateTime now)
    {
        if (Entries.TryGetValue(key, out var entry) && now - entry.StartUtc < Window)
            Entries[key] = (entry.Count + 1, entry.StartUtc);
        else
            Entries[key] = (1, now);
    }
}
