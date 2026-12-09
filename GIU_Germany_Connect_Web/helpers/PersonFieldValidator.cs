using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace GIU_Germany_Connect_Web.Helpers;

// One set of rules for name / email / phone / password, shared by the Add* admin forms and admin registration.
public static class PersonFieldValidator
{
    public static void Validate(ModelStateDictionary modelState, string? fullName, string? email, string? phone, string? password)
    {
        if (string.IsNullOrWhiteSpace(fullName)) modelState.AddModelError("fullName", "Full name is required.");
        else if (fullName.Trim().Length > 150) modelState.AddModelError("fullName", "Full name must be 150 characters or fewer.");

        if (string.IsNullOrWhiteSpace(email)) modelState.AddModelError("email", "Email is required.");
        else if (email.Trim().Length > 150) modelState.AddModelError("email", "Email must be 150 characters or fewer.");
        else if (!new System.ComponentModel.DataAnnotations.EmailAddressAttribute().IsValid(email.Trim()))
            modelState.AddModelError("email", "Enter a valid email address.");

        if (!string.IsNullOrWhiteSpace(phone) && phone.Trim().Length > 30)
            modelState.AddModelError("phone", "Phone must be 30 characters or fewer.");

        if (string.IsNullOrWhiteSpace(password)) modelState.AddModelError("password", "Password is required.");
        else if (password.Length > 100) modelState.AddModelError("password", "Password must be 100 characters or fewer.");
    }
}
