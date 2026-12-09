
REPORT zfi_open_items.

TYPE-POOLS: slis.

*---------------------------------------------------------------------*
* SCTASK-001 : FI Open Item Inquiry
* BEFORE - Sample Demo Data Only
*---------------------------------------------------------------------*

TYPES: BEGIN OF ty_fi_open_item,
         bukrs TYPE c LENGTH 4,
         hkont TYPE c LENGTH 10,
         waers TYPE c LENGTH 5,
         gjahr TYPE c LENGTH 4,
         belnr TYPE c LENGTH 10,
         buzei TYPE c LENGTH 3,
         budat TYPE d,
         bldat TYPE d,
         blart TYPE c LENGTH 2,
         sgtxt TYPE c LENGTH 40,
         wrbtr TYPE p LENGTH 12 DECIMALS 0,
       END OF ty_fi_open_item.

DATA: gt_item   TYPE STANDARD TABLE OF ty_fi_open_item,
      gs_item   TYPE ty_fi_open_item,
      gt_fcat   TYPE slis_t_fieldcat_alv,
      gs_fcat   TYPE slis_fieldcat_alv,
      gs_layout TYPE slis_layout_alv,
      gv_total  TYPE p LENGTH 12 DECIMALS 0,
      gv_rows   TYPE i.

*---------------------------------------------------------------------*
* Selection Screen
*---------------------------------------------------------------------*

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

*---------------------------------------------------------------------*
* Initialization
*---------------------------------------------------------------------*

INITIALIZATION.

  tit1 = '법인별 미결항목 조회'.
  lbl1 = '결산 기준일'.
  lbl2 = '회사코드'.
  lbl3 = 'G/L 계정'.

*---------------------------------------------------------------------*
* Main Process
*---------------------------------------------------------------------*

START-OF-SELECTION.

  IF p_date <> '20261130'.
    MESSAGE 'Demo data: 2026.11.30 only.'
      TYPE 'I'.
    RETURN.
  ENDIF.

  PERFORM load_open_items.
  PERFORM generate_open_items.
  PERFORM filter_data.
  PERFORM calculate_total.
  PERFORM display_alv.

*---------------------------------------------------------------------*
* Add Open Item
*---------------------------------------------------------------------*

FORM add_item USING pv_bukrs TYPE c
                    pv_hkont TYPE c
                    pv_belnr TYPE c
                    pv_date  TYPE c
                    pv_text  TYPE c
                    pv_amt   TYPE i.

  CLEAR gs_item.

  gs_item-bukrs = pv_bukrs.
  gs_item-hkont = pv_hkont.
  gs_item-waers = 'KRW'.
  gs_item-gjahr = '2026'.
  gs_item-belnr = pv_belnr.
  gs_item-buzei = '001'.
  gs_item-budat = pv_date.
  gs_item-bldat = gs_item-budat - 1.
  gs_item-blart = 'SA'.
  gs_item-sgtxt = pv_text.
  gs_item-wrbtr = pv_amt.

  APPEND gs_item TO gt_item.

ENDFORM.

*---------------------------------------------------------------------*
* Original Sample Items - 18 Records
*---------------------------------------------------------------------*

FORM load_open_items.

  CLEAR gt_item.

* Company 1000

  PERFORM add_item USING
    '1000' '210100' '1900010211'
    '20261118' '11월 운송비' 7000000.

  PERFORM add_item USING
    '1000' '210100' '1900010234'
    '20261125' '11월 용역비' 3500000.

  PERFORM add_item USING
    '1000' '210300' '1900010311'
    '20261120' '설비 유지보수' 14800000.

  PERFORM add_item USING
    '1000' '210300' '1900010312'
    '20261123' '자재 구매' 6000000.

  PERFORM add_item USING
    '1000' '210300' '1900010313'
    '20261127' '시스템 운영비' 4000000.

  PERFORM add_item USING
    '1000' '210400' '1900010411'
    '20261115' '계약 선수금' 10000000.

  PERFORM add_item USING
    '1000' '210400' '1900010412'
    '20261126' '납품 선수금' 5000000.

* Company 2000

  PERFORM add_item USING
    '2000' '210100' '1900020110'
    '20261121' '11월 외주비' 3200000.

  PERFORM add_item USING
    '2000' '210300' '1900020311'
    '20261119' '부품 구매' 12000000.

  PERFORM add_item USING
    '2000' '210300' '1900020312'
    '20261128' '장비 임차료' 4600000.

  PERFORM add_item USING
    '2000' '210300' '1900020313'
    '20261129' '유지보수비' 2000000.

  PERFORM add_item USING
    '2000' '210400' '1900020411'
    '20261125' '계약 선수금' 8000000.

  PERFORM add_item USING
    '2000' '210400' '1900020412'
    '20261127' '납품 선수금' 4000000.

* Company 3000

  PERFORM add_item USING
    '3000' '210100' '1900030111'
    '20261120' '물류비' 5200000.

  PERFORM add_item USING
    '3000' '210100' '1900030112'
    '20261126' '시설 관리비' 3500000.

  PERFORM add_item USING
    '3000' '210200' '1900030211'
    '20261130' '원천세 예수금' 4500000.

  PERFORM add_item USING
    '3000' '210300' '1900030311'
    '20261122' '설비 구매' 25000000.

  PERFORM add_item USING
    '3000' '210300' '1900030312'
    '20261129' '외주 정산' 7500000.

ENDFORM.

*---------------------------------------------------------------------*
* Generate Additional Sample Items - 132 Records
*---------------------------------------------------------------------*

FORM generate_open_items.

  DATA: lv_company TYPE i,
        lv_account TYPE i,
        lv_index   TYPE i,
        lv_count   TYPE i,
        lv_seq     TYPE i,
        lv_amount  TYPE i,
        lv_day     TYPE i,
        lv_variant TYPE i,
        lv_bukrs   TYPE n LENGTH 4,
        lv_hkont   TYPE n LENGTH 6,
        lv_docnum  TYPE n LENGTH 10,
        lv_date    TYPE d,
        lv_text    TYPE c LENGTH 40.

  lv_seq = 1900090000.
  CLEAR lv_index.

  DO 5 TIMES.

    lv_company = sy-index.
    lv_bukrs = lv_company * 1000.

    DO 8 TIMES.

      lv_account = sy-index.
      lv_hkont = 210000 + lv_account * 100.

*     Preserve original sample accounts.

      IF lv_company = 1 AND lv_account <= 4.
        CONTINUE.
      ENDIF.

      IF lv_company = 2 AND
         ( lv_account = 1 OR
           lv_account = 3 OR
           lv_account = 4 ).
        CONTINUE.
      ENDIF.

      IF lv_company = 3 AND lv_account <= 3.
        CONTINUE.
      ENDIF.

      ADD 1 TO lv_index.

      IF lv_index <= 12.
        lv_count = 5.
      ELSE.
        lv_count = 4.
      ENDIF.

      DO lv_count TIMES.

        lv_variant = sy-index MOD 5.

        CASE lv_account.

          WHEN 1.

            CASE lv_variant.
              WHEN 1.
                lv_text = '11월 물류비'.
              WHEN 2.
                lv_text = '시설 관리 용역비'.
              WHEN 3.
                lv_text = '시스템 운영비'.
              WHEN 4.
                lv_text = '외주 인건비'.
              WHEN OTHERS.
                lv_text = '전력 사용료'.
            ENDCASE.

          WHEN 2.

            CASE lv_variant.
              WHEN 1.
                lv_text = '급여 원천세'.
              WHEN 2.
                lv_text = '사회보험 예수금'.
              WHEN 3.
                lv_text = '기타 공제금'.
              WHEN 4.
                lv_text = '지방소득세 예수금'.
              WHEN OTHERS.
                lv_text = '원천징수 정산'.
            ENDCASE.

          WHEN 3.

            CASE lv_variant.
              WHEN 1.
                lv_text = '생산설비 구매'.
              WHEN 2.
                lv_text = '원자재 구매대금'.
              WHEN 3.
                lv_text = '부품 공급대금'.
              WHEN 4.
                lv_text = '장비 임차료'.
              WHEN OTHERS.
                lv_text = '유지보수 계약금'.
            ENDCASE.

          WHEN 4.

            CASE lv_variant.
              WHEN 1.
                lv_text = '프로젝트 계약 선수금'.
              WHEN 2.
                lv_text = '제품 납품 선수금'.
              WHEN 3.
                lv_text = '설비 공급 선수금'.
              WHEN 4.
                lv_text = '용역 계약 선수금'.
              WHEN OTHERS.
                lv_text = '수주 계약 선수금'.
            ENDCASE.

          WHEN 5.

            lv_text = '11월 세금 정산'.

          WHEN 6.

            lv_text = '법인세 결산 조정'.

          WHEN 7.

            lv_text = '매출 부가세 정산'.

          WHEN 8.

            CASE lv_variant.
              WHEN 1.
                lv_text = '기타 계약 채무'.
              WHEN 2.
                lv_text = '보증금 정산'.
              WHEN 3.
                lv_text = '미지급 정산금'.
              WHEN 4.
                lv_text = '사업비 정산'.
              WHEN OTHERS.
                lv_text = '기타 유동부채'.
            ENDCASE.

        ENDCASE.

        ADD 1 TO lv_seq.
        lv_docnum = lv_seq.

        lv_amount = ( lv_company * 13
                    + lv_account * 7
                    + sy-index * 3 ) * 100000.

        lv_day = ( lv_index + sy-index * 3 )
                 MOD 30.

        lv_date = '20261101'.
        lv_date = lv_date + lv_day.

        CLEAR gs_item.

        gs_item-bukrs = lv_bukrs.
        gs_item-hkont = lv_hkont.
        gs_item-waers = 'KRW'.
        gs_item-gjahr = '2026'.
        gs_item-belnr = lv_docnum.
        gs_item-buzei = '001'.
        gs_item-budat = lv_date.
        gs_item-bldat = lv_date - 1.
        gs_item-blart = 'SA'.
        gs_item-sgtxt = lv_text.
        gs_item-wrbtr = lv_amount.

        APPEND gs_item TO gt_item.

      ENDDO.

    ENDDO.

  ENDDO.

ENDFORM.

*---------------------------------------------------------------------*
* Filter Data
*---------------------------------------------------------------------*

FORM filter_data.

  IF p_bukrs IS NOT INITIAL.
    DELETE gt_item WHERE bukrs <> p_bukrs.
  ENDIF.

  IF p_hkont IS NOT INITIAL.
    DELETE gt_item WHERE hkont <> p_hkont.
  ENDIF.

  SORT gt_item BY budat DESCENDING
                  bukrs belnr.

ENDFORM.

*---------------------------------------------------------------------*
* Calculate Total
*---------------------------------------------------------------------*

FORM calculate_total.

  CLEAR gv_total.

  DESCRIBE TABLE gt_item LINES gv_rows.

  LOOP AT gt_item INTO gs_item.
    ADD gs_item-wrbtr TO gv_total.
  ENDLOOP.

ENDFORM.

*---------------------------------------------------------------------*
* ALV Header
*---------------------------------------------------------------------*

FORM top_of_page.

  DATA: lt_header TYPE slis_t_listheader,
        ls_header TYPE slis_listheader,
        lv_total  TYPE c LENGTH 25,
        lv_rows   TYPE c LENGTH 10,
        lv_bukrs  TYPE c LENGTH 10,
        lv_hkont  TYPE c LENGTH 10.

  WRITE gv_total TO lv_total DECIMALS 0.
  WRITE gv_rows TO lv_rows.

  CONDENSE: lv_total, lv_rows.

  lv_bukrs = p_bukrs.
  lv_hkont = p_hkont.

  IF lv_bukrs IS INITIAL.
    lv_bukrs = '전체'.
  ENDIF.

  IF lv_hkont IS INITIAL.
    lv_hkont = '전체'.
  ENDIF.

  CLEAR ls_header.
  ls_header-typ = 'H'.
  ls_header-info = '법인별 미결항목 조회'.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '결산 기준일'.
  ls_header-info = '2026.11.30'.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '조회 조건'.

  CONCATENATE
    '회사코드:' lv_bukrs
    '/ G/L 계정:' lv_hkont
    '/ KRW'
    INTO ls_header-info
    SEPARATED BY space.

  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '미결 전표'.

  CONCATENATE lv_rows '건'
    INTO ls_header-info.

  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '미결금액 합계'.

  CONCATENATE lv_total 'KRW'
    INTO ls_header-info
    SEPARATED BY space.

  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'A'.
  ls_header-info =
    '결산 기준일 현재 미결 상태인 회계 전표 내역'.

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

  gs_fcat-fieldname    = pv_field.
  gs_fcat-tabname      = 'GT_ITEM'.
  gs_fcat-seltext_l    = pv_text.
  gs_fcat-seltext_m    = pv_text.
  gs_fcat-seltext_s    = pv_text.
  gs_fcat-reptext_ddic = pv_text.
  gs_fcat-outputlen    = pv_len.

  CASE pv_field.

    WHEN 'WRBTR'.

      gs_fcat-datatype     = 'DEC'.
      gs_fcat-inttype      = 'P'.
      gs_fcat-intlen       = 12.
      gs_fcat-decimals_out = '0'.
      gs_fcat-just         = 'R'.
      gs_fcat-do_sum       = 'X'.

    WHEN 'BUDAT' OR 'BLDAT'.

      gs_fcat-datatype = 'DATS'.
      gs_fcat-inttype  = 'D'.

    WHEN OTHERS.

      gs_fcat-datatype = 'CHAR'.
      gs_fcat-inttype  = 'C'.

  ENDCASE.

  APPEND gs_fcat TO gt_fcat.

ENDFORM.

*---------------------------------------------------------------------*
* Display Open Item ALV
*---------------------------------------------------------------------*

FORM display_alv.

  IF gt_item IS INITIAL.
    MESSAGE '미결항목이 없습니다.' TYPE 'I'.
    RETURN.
  ENDIF.

  CLEAR: gt_fcat, gs_layout.

  PERFORM add_field USING
    'BUKRS' '회사코드' 10.

  PERFORM add_field USING
    'HKONT' 'G/L 계정' 12.

  PERFORM add_field USING
    'GJAHR' '회계연도' 10.

  PERFORM add_field USING
    'BELNR' '전표번호' 14.

  PERFORM add_field USING
    'BUZEI' '항목' 6.

  PERFORM add_field USING
    'BLART' '전표유형' 10.

  PERFORM add_field USING
    'BUDAT' '전기일' 12.

  PERFORM add_field USING
    'BLDAT' '증빙일' 12.

  PERFORM add_field USING
    'SGTXT' '적요' 30.

  PERFORM add_field USING
    'WRBTR' '미결금액' 18.

  PERFORM add_field USING
    'WAERS' '통화' 6.

  gs_layout-zebra = 'X'.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      i_callback_program     = sy-repid
      i_callback_top_of_page = 'TOP_OF_PAGE'
      i_grid_title           = '법인별 미결항목 조회'
      is_layout              = gs_layout
      it_fieldcat            = gt_fcat
    TABLES
      t_outtab               = gt_item
    EXCEPTIONS
      program_error          = 1
      OTHERS                 = 2.

  IF sy-subrc <> 0.
    MESSAGE 'ALV display error.' TYPE 'I'.
  ENDIF.

ENDFORM.