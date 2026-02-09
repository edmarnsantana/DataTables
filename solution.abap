*&---------------------------------------------------------------------*
*&  Solution for Sending Boleto via Email
*&---------------------------------------------------------------------*

* This code snippet demonstrates how to implement the requested functionality.
* You need to integrate this into your existing report.

DATA: g_email_address TYPE ad_smtpadr.

*----------------------------------------------------------------------*
*       FORM send_boleto_email                                         *
*----------------------------------------------------------------------*
*       This form should be called when the new "Send Email" button is clicked.
*----------------------------------------------------------------------*
FORM send_boleto_email.
  DATA: lv_returncode TYPE c,
        lt_fields     TYPE TABLE OF sval,
        ls_field      TYPE sval.

  DATA: lt_otf_data    TYPE TABLE OF itcoo,    " Standard OTF table type
        lv_pdf_xstring TYPE xstring,           " PDF as XSTRING
        lt_pdf_content TYPE solix_tab,         " PDF content for email attachment
        lv_pdf_size    TYPE i,
        lt_lines_dummy TYPE TABLE OF tline.    " Dummy table for CONVERT_OTF

  DATA: lo_send_request TYPE REF TO cl_bcs,
        lo_document     TYPE REF TO cl_document_bcs,
        lo_recipient    TYPE REF TO if_recipient_bcs,
        lx_bcs          TYPE REF TO cx_bcs.

  DATA: lt_body_text TYPE bcsy_text,
        lv_subject   TYPE so_obj_des.

  " 1. Popup to get Email Address
  CLEAR: ls_field, lt_fields.
  ls_field-tabname   = 'ADR6'.
  ls_field-fieldname = 'SMTP_ADDR'.
  ls_field-fieldtext = 'E-mail do Destinatário'. " Recipient Email
  ls_field-value     = g_email_address.          " Default value if available
  APPEND ls_field TO lt_fields.

  CALL FUNCTION 'POPUP_GET_VALUES'
    EXPORTING
      popup_title = 'Enviar Boleto por E-mail'
    IMPORTING
      returncode  = lv_returncode
    TABLES
      fields      = lt_fields.

  IF lv_returncode = 'A'. " User cancelled
    RETURN.
  ENDIF.

  READ TABLE lt_fields INTO ls_field INDEX 1.
  g_email_address = ls_field-value.

  IF g_email_address IS INITIAL.
    MESSAGE 'E-mail não informado.' TYPE 'I'.
    RETURN.
  ENDIF.


  " 2. Generate PDF (Get OTF/PDF data)
  " You need to modify your existing PERFORM imprimir_boleto to support returning
  " the OTF data instead of printing directly.
  " Let's assume you create a wrapper or modify it to accept an importing parameter 'iv_get_otf'.

  " Example call (conceptual):
  PERFORM imprimir_boleto USING 'X' " Get OTF flag
                          CHANGING lt_otf_data.

  IF lt_otf_data IS INITIAL.
    MESSAGE 'Erro ao gerar boleto.' TYPE 'E'.
    RETURN.
  ENDIF.

  " Convert OTF to PDF
  CALL FUNCTION 'CONVERT_OTF'
    EXPORTING
      format                = 'PDF'
    IMPORTING
      bin_filesize          = lv_pdf_size
      bin_file              = lv_pdf_xstring
    TABLES
      otf                   = lt_otf_data
      lines                 = lt_lines_dummy " Use dummy table or omit if not needed
    EXCEPTIONS
      err_max_linewidth     = 1
      err_format            = 2
      err_conv_not_possible = 3
      err_bad_otf           = 4
      OTHERS                = 5.

  IF sy-subrc <> 0.
    MESSAGE 'Erro ao converter para PDF.' TYPE 'E'.
    RETURN.
  ENDIF.

  " Convert XSTRING to SOLIX_TAB for attachment
  lt_pdf_content = cl_bcs_convert=>xstring_to_solix( iv_xstring = lv_pdf_xstring ).


  " 3. Send Email using CL_BCS
  TRY.
      lo_send_request = cl_bcs=>create_persistent( ).

      " Email Content
      lv_subject = 'Boleto em Anexo'.
      APPEND 'Segue em anexo o boleto solicitado.' TO lt_body_text.

      lo_document = cl_document_bcs=>create_document(
        i_type    = 'RAW'
        i_text    = lt_body_text
        i_subject = lv_subject ).

      " Add Attachment
      lo_document->add_attachment(
        i_attachment_type    = 'PDF'
        i_attachment_subject = 'Boleto.pdf'
        i_att_content_hex    = lt_pdf_content ).

      lo_send_request->set_document( lo_document ).

      " Set Recipient
      lo_recipient = cl_cam_address_bcs=>create_internet_address( g_email_address ).
      lo_send_request->add_recipient( lo_recipient ).

      " Send Immediately
      lo_send_request->set_send_immediately( 'X' ).

      " Send
      IF lo_send_request->send( i_with_error_screen = 'X' ) = 'X'.
        COMMIT WORK.
        MESSAGE 'E-mail enviado com sucesso!' TYPE 'S'.
      ELSE.
        ROLLBACK WORK.
        MESSAGE 'Erro ao enviar e-mail.' TYPE 'E'.
      ENDIF.

    CATCH cx_bcs INTO lx_bcs.
      MESSAGE lx_bcs->get_text( ) TYPE 'E'.
  ENDTRY.

ENDFORM.


*----------------------------------------------------------------------*
*       FORM imprimir_boleto (Conceptual Modification)                 *
*----------------------------------------------------------------------*
* This is how your existing routine might look, or how you should adapt it.
* Add an optional parameter to capture OTF data.
*----------------------------------------------------------------------*
FORM imprimir_boleto USING iv_get_otf TYPE char1
                     CHANGING ct_otf_data TYPE tsfotf. " Standard Table type for OTF

  DATA: ls_control_param TYPE ssfctrlop,
        ls_output_options TYPE ssfcompop,
        ls_job_output_info TYPE ssfcrescl.

  " Set Smartform Control Parameters
  ls_control_param-no_dialog = 'X'.
  ls_control_param-getotf    = iv_get_otf. " 'X' to get OTF, ' ' to print
  ls_control_param-preview   = ' '.        " No preview for email

  IF iv_get_otf IS INITIAL.
      ls_control_param-no_dialog = ' '.    " Allow dialog for normal print
      ls_control_param-preview   = 'X'.
  ENDIF.

  " Call Smartform
  " CALL FUNCTION lv_fm_name
  "   EXPORTING
  "     control_parameters = ls_control_param
  "     output_options     = ls_output_options
  "   IMPORTING
  "     job_output_info    = ls_job_output_info
  "   EXCEPTIONS
  "     formatting_error   = 1
  "     internal_error     = 2
  "     send_error         = 3
  "     user_canceled      = 4
  "     OTHERS             = 5.

  " If getting OTF, return it
  IF iv_get_otf = 'X'.
    ct_otf_data = ls_job_output_info-otfdata.
  ENDIF.

ENDFORM.
