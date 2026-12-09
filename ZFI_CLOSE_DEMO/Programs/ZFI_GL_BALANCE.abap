
REPORT zfi_gl_balance.

*---------------------------------------------------------------------*
* SCTASK-001 : FI G/L Balance Inquiry
*---------------------------------------------------------------------*

TYPE-POOLS: slis.

*---------------------------------------------------------------------*
* Data Structures
*---------------------------------------------------------------------*

TYPES: BEGIN OF ty_balance,
         bukrs   TYPE c LENGTH 4,
         hkont   TYPE c LENGTH 10,
         txt50   TYPE c LENGTH 30,
         balance TYPE p LENGTH 12 DECIMALS 0,
         waers   TYPE c LENGTH 5,
       END OF ty_balance.

DATA: gt_balance TYPE STANDARD TABLE OF ty_balance,
      gs_balance TYPE ty_balance,
      gt_fcat    TYPE slis_t_fieldcat_alv,
      gs_fcat    TYPE slis_fieldcat_alv,
      gs_layout  TYPE slis_layout_alv,
      gv_total   TYPE p LENGTH 12 DECIMALS 0,
      gv_rows    TYPE i.

SELECTION-SCREEN BEGIN OF BLOCK b1
  WITH FRAME TITLE tit1.

SELECTION-SCREEN BEGIN OF LINE.
SELECTION-SCREEN COMMENT 1(25) lbl1
  FOR FIELD p_date.
PARAMETERS p_date TYPE d DEFAULT '20261130'
  OBLIGATORY.
SELECTION-SCREEN END OF LINE.

SELECTION-SCREEN BEGIN OF LINE.
SELECTION-SCREEN COMMENT 1(25) lbl2
  FOR FIELD p_bukrs.
PARAMETERS p_bukrs TYPE c LENGTH 4.
SELECTION-SCREEN END OF LINE.

SELECTION-SCREEN BEGIN OF LINE.
SELECTION-SCREEN COMMENT 1(25) lbl3
  FOR FIELD p_hkont.
PARAMETERS p_hkont TYPE c LENGTH 10.
SELECTION-SCREEN END OF LINE.

SELECTION-SCREEN END OF BLOCK b1.

INITIALIZATION.

  tit1 = '계정별 잔액 조회'.
  lbl1 = '결산 기준일'.
  lbl2 = '회사코드'.
  lbl3 = 'G/L 계정'.

START-OF-SELECTION.

  IF p_date <> '20261130'.
    MESSAGE 'Demo data: 2026.11.30 only.'
      TYPE 'I'.
    RETURN.
  ENDIF.

  PERFORM load_balance_data.
  PERFORM filter_data.
  PERFORM calculate_total.
  PERFORM display_alv.

*---------------------------------------------------------------------*
* Sample Balance Data
*---------------------------------------------------------------------*

FORM add_balance USING pv_bukrs TYPE c
                       pv_hkont TYPE c
                       pv_name  TYPE c
                       pv_amt   TYPE i.

  CLEAR gs_balance.

  gs_balance-bukrs   = pv_bukrs.
  gs_balance-hkont   = pv_hkont.
  gs_balance-txt50   = pv_name.
  gs_balance-balance = pv_amt.
  gs_balance-waers   = 'KRW'.

  APPEND gs_balance TO gt_balance.

ENDFORM.

FORM load_balance_data.

  DATA: lv_company TYPE i,
        lv_account TYPE i,
        lv_index   TYPE i,
        lv_count   TYPE i,
        lv_amount  TYPE i,
        lv_total   TYPE i,
        lv_bukrs   TYPE n LENGTH 4,
        lv_hkont   TYPE n LENGTH 6,
        lv_name    TYPE c LENGTH 30.

  CLEAR gt_balance.

  PERFORM add_balance USING
    '1000' '210100' '미지급비용' 10500000.

  PERFORM add_balance USING
    '1000' '210200' '예수금' 0.

  PERFORM add_balance USING
    '1000' '210300' '미지급금' 24800000.

  PERFORM add_balance USING
    '1000' '210400' '선수금' 15000000.

  PERFORM add_balance USING
    '2000' '210100' '미지급비용' 3200000.

  PERFORM add_balance USING
    '2000' '210300' '미지급금' 18600000.

  PERFORM add_balance USING
    '2000' '210400' '선수금' 12000000.

  PERFORM add_balance USING
    '3000' '210100' '미지급비용' 8700000.

  PERFORM add_balance USING
    '3000' '210200' '예수금' 4500000.

  PERFORM add_balance USING
    '3000' '210300' '미지급금' 32500000.

  CLEAR lv_index.

  DO 5 TIMES.

    lv_company = sy-index.
    lv_bukrs = lv_company * 1000.

    DO 8 TIMES.

      lv_account = sy-index.
      lv_hkont = 210000 + lv_account * 100.

      READ TABLE gt_balance
        TRANSPORTING NO FIELDS
        WITH KEY bukrs = lv_bukrs
                 hkont = lv_hkont.

      IF sy-subrc = 0.
        CONTINUE.
      ENDIF.

      CASE lv_account.
        WHEN 1.
          lv_name = '미지급비용'.
        WHEN 2.
          lv_name = '예수금'.
        WHEN 3.
          lv_name = '미지급금'.
        WHEN 4.
          lv_name = '선수금'.
        WHEN 5.
          lv_name = '미지급세금'.
        WHEN 6.
          lv_name = '미지급법인세'.
        WHEN 7.
          lv_name = '부가세예수금'.
        WHEN 8.
          lv_name = '기타유동부채'.
      ENDCASE.

      ADD 1 TO lv_index.

      IF lv_index <= 12.
        lv_count = 5.
      ELSE.
        lv_count = 4.
      ENDIF.

      CLEAR lv_total.

      DO lv_count TIMES.

        lv_amount = ( lv_company * 13
                    + lv_account * 7
                    + sy-index * 3 ) * 100000.

        ADD lv_amount TO lv_total.

      ENDDO.

      CLEAR gs_balance.

      gs_balance-bukrs   = lv_bukrs.
      gs_balance-hkont   = lv_hkont.
      gs_balance-txt50   = lv_name.
      gs_balance-balance = lv_total.
      gs_balance-waers   = 'KRW'.

      APPEND gs_balance TO gt_balance.

    ENDDO.

  ENDDO.

ENDFORM.

*---------------------------------------------------------------------*
* Filter
*---------------------------------------------------------------------*

FORM filter_data.

  IF p_bukrs IS NOT INITIAL.
    DELETE gt_balance WHERE bukrs <> p_bukrs.
  ENDIF.

  IF p_hkont IS NOT INITIAL.
    DELETE gt_balance WHERE hkont <> p_hkont.
  ENDIF.

  SORT gt_balance BY bukrs hkont.

ENDFORM.

FORM calculate_total.

  CLEAR gv_total.

  DESCRIBE TABLE gt_balance LINES gv_rows.

  LOOP AT gt_balance INTO gs_balance.
    ADD gs_balance-balance TO gv_total.
  ENDLOOP.

ENDFORM.

*---------------------------------------------------------------------*
* ALV Header
*---------------------------------------------------------------------*

FORM top_of_page.

  DATA: lt_header TYPE slis_t_listheader,
        ls_header TYPE slis_listheader,
        lv_total  TYPE c LENGTH 25,
        lv_rows   TYPE c LENGTH 10.

  WRITE gv_total TO lv_total DECIMALS 0.
  WRITE gv_rows TO lv_rows.

  CONDENSE: lv_total, lv_rows.

  CLEAR ls_header.
  ls_header-typ = 'H'.
  ls_header-info = '계정별 잔액 조회'.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '결산 기준일'.
  ls_header-info = '2026.11.30'.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '조회 건수'.

  CONCATENATE lv_rows '행'
    INTO ls_header-info.

  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '결산잔액 합계'.

  CONCATENATE lv_total 'KRW'
    INTO ls_header-info
    SEPARATED BY space.

  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'A'.
  ls_header-info = '결산 기준일 현재 회사코드별 G/L 계정 잔액 현황'.
  APPEND ls_header TO lt_header.

  CALL FUNCTION 'REUSE_ALV_COMMENTARY_WRITE'
    EXPORTING
      it_list_commentary = lt_header.

ENDFORM.

*---------------------------------------------------------------------*
* ALV Field Catalog
*---------------------------------------------------------------------*

FORM add_field USING pv_field TYPE c
                     pv_text  TYPE c
                     pv_len   TYPE i.

  CLEAR gs_fcat.

  gs_fcat-fieldname = pv_field.
  gs_fcat-tabname   = 'GT_BALANCE'.
  gs_fcat-seltext_l = pv_text.
  gs_fcat-seltext_m = pv_text.
  gs_fcat-seltext_s = pv_text.
  gs_fcat-outputlen = pv_len.

  IF pv_field = 'BALANCE'.
    gs_fcat-datatype     = 'DEC'.
    gs_fcat-inttype      = 'P'.
    gs_fcat-intlen       = 12.
    gs_fcat-decimals_out = '0'.
    gs_fcat-just         = 'R'.
    gs_fcat-do_sum       = 'X'.
  ELSE.
    gs_fcat-datatype = 'CHAR'.
    gs_fcat-inttype  = 'C'.
  ENDIF.

  APPEND gs_fcat TO gt_fcat.

ENDFORM.

*---------------------------------------------------------------------*
* Display Balance ALV
*---------------------------------------------------------------------*

FORM display_alv.

  IF gt_balance IS INITIAL.
    MESSAGE '조회 결과가 없습니다.' TYPE 'I'.
    RETURN.
  ENDIF.

  CLEAR: gt_fcat, gs_layout.

  PERFORM add_field USING
    'BUKRS' '회사코드' 12.

  PERFORM add_field USING
    'HKONT' 'G/L 계정' 14.

  PERFORM add_field USING
    'TXT50' '계정명' 24.

  PERFORM add_field USING
    'BALANCE' '결산잔액' 20.

  PERFORM add_field USING
    'WAERS' '통화' 8.

  gs_layout-zebra = 'X'.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      i_callback_program     = sy-repid
      i_callback_top_of_page = 'TOP_OF_PAGE'
      i_grid_title           = '계정별 잔액 조회'
      is_layout              = gs_layout
      it_fieldcat            = gt_fcat
    TABLES
      t_outtab               = gt_balance
    EXCEPTIONS
      program_error          = 1
      OTHERS                 = 2.

  IF sy-subrc <> 0.
    MESSAGE 'ALV display error.' TYPE 'I'.
  ENDIF.

ENDFORM.