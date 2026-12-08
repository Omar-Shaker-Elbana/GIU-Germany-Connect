namespace GIU_Germany_Connect_Web.Helpers;

// The CV is stored as a reference, not as an uploaded file: either an absolute http(s)
// URL or a relative path inside the application (for example uploads/cv.pdf).
// This shared validator keeps the Admin Add Student and Student Profile Edit rules identical.
public static class CvReferenceValidator
{
    public const int MaxLength = 300;

    public const string InvalidMessage =
        "Enter the CV as an http(s) link or a relative file path such as cv/my_cv.pdf.";

    // Returns true for an empty value or a supported CV reference. For non-empty values,
    // normalizedValue is the trimmed value that should be stored.
    public static bool TryNormalize(string? value, out string? normalizedValue, out string? errorMessage)
    {
        normalizedValue = null;
        errorMessage = null;

        if (string.IsNullOrWhiteSpace(value)) return true;

        var cv = value.Trim();

        if (cv.Length > MaxLength)
        {
            errorMessage = $"The CV link or path can be at most {MaxLength} characters.";
            return false;
        }

        // Newlines, tabs and other control characters are never valid in a stored reference.
        if (cv.Any(char.IsControl))
        {
            errorMessage = InvalidMessage;
            return false;
        }

        // Protocol-relative URLs (//example.com/file), rooted paths (/var/cv.pdf) and
        // Windows/UNC paths (\\server\share or cv\my_cv.pdf) are not supported references.
        if (cv.StartsWith('/') || cv.StartsWith('\\') || cv.Contains('\\'))
        {
            errorMessage = InvalidMessage;
            return false;
        }

        // Reject Windows drive paths such as C:/cv.pdf.
        if (cv.Length >= 2 && char.IsLetter(cv[0]) && cv[1] == ':')
        {
            errorMessage = InvalidMessage;
            return false;
        }

        if (Uri.TryCreate(cv, UriKind.Absolute, out var uri))
        {
            // Only absolute http/https URLs are accepted; javascript:, data:, file:, ftp:
            // and every other scheme is rejected.
            if (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps)
            {
                errorMessage = InvalidMessage;
                return false;
            }

            if (string.IsNullOrWhiteSpace(uri.Host))
            {
                errorMessage = InvalidMessage;
                return false;
            }

            normalizedValue = cv;
            return true;
        }

        // Anything left with a colon is an unsupported scheme, not a relative path.
        if (cv.Contains(':'))
        {
            errorMessage = InvalidMessage;
            return false;
        }

        normalizedValue = cv;
        return true;
    }
}
