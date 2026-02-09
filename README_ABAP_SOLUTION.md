# Solution for Sending Boleto via Email

This document explains how to add the "Send Email" functionality to your existing ABAP report.

## 1. Modify the GUI Status or Selection Screen

You need to add a button to trigger the email sending process.

### Option A: Using `SELECTION-SCREEN` Function Key
Add this to your report definition:

```abap
SELECTION-SCREEN FUNCTION KEY 1.

INITIALIZATION.
  CONCATENATE 'Enviar E-mail' INTO sscrfields-functxt_01.

AT SELECTION-SCREEN.
  CASE sy-ucomm.
    WHEN 'FC01'.
      PERFORM send_boleto_email.
  ENDCASE.
```

### Option B: Using GUI Status (PF-STATUS)
If you have a custom GUI Status:
1. Go to transaction SE41 or double-click on `SET PF-STATUS 'YOUR_STATUS'`.
2. Add a new function code (e.g., `SEND_MAIL`) to the Application Toolbar.
3. Assign an icon (e.g., `ICON_MAIL`) and text "Enviar E-mail".
4. Handle the user command in your report:

```abap
AT USER-COMMAND.
  CASE sy-ucomm.
    WHEN 'SEND_MAIL'.
      PERFORM send_boleto_email.
  ENDCASE.
```

## 2. Add the `send_boleto_email` Subroutine

Copy the subroutine `send_boleto_email` from `solution.abap` and paste it into your report. This subroutine handles:
1. Asking for the email address via a popup.
2. Generating the PDF data (OTF).
3. Sending the email with the PDF attachment.

## 3. Adapt `imprimir_boleto` to Return PDF Data

Your existing `PERFORM imprimir_boleto` likely prints directly to the spool. You need to modify it to return the OTF (Output Text Format) data when called for email purposes.

**Identify your Smartform call:**
Look for `CALL FUNCTION 'SSF_FUNCTION_MODULE_NAME'` and the subsequent `CALL FUNCTION lv_fm_name`.

**Modify the Smartform parameters:**
When sending by email, set the control parameters as follows:
- `control_parameters-getotf = 'X'`. This tells the Smartform to return the OTF data instead of printing.
- `control_parameters-no_dialog = 'X'`. Avoids the print dialog popup.

**Example Modification:**
See the `imprimir_boleto` example in `solution.abap` for a conceptual implementation.

## 4. Dependencies
Ensure your system has the following classes/function modules available (standard in most SAP NetWeaver systems):
- `CL_BCS` (Business Communication Service)
- `POPUP_GET_VALUES`
- `CONVERT_OTF`
- `SSF_FUNCTION_MODULE_NAME` (if using Smartforms)

## 5. Testing
1. Run your report.
2. Click the new "Enviar E-mail" button.
3. Enter a valid email address in the popup.
4. Check transaction `SOST` to verify if the email was sent and if the attachment is correct.
