REPORT zfi_close_statement.

*---------------------------------------------------------------------*
* SCTASK-001 : FI Closing Statement
*---------------------------------------------------------------------*

TYPE-POOLS: slis.

*---------------------------------------------------------------------*
* Data Structures
*---------------------------------------------------------------------*

TYPES: BEGIN OF ty_fi_balance,
         bukrs   TYPE c LENGTH 4,
         hkont   TYPE c LENGTH 10,
         txt50   TYPE c LENGTH 30,
         balance TYPE p LENGTH 12 DECIMALS 0,
         waers   TYPE c LENGTH 5,
         cnt     TYPE i,
         expand  TYPE c LENGTH 1,
         rowcolor TYPE c LENGTH 4,
       END OF ty_fi_balance.

TYPES: BEGIN OF ty_fi_detail,
         bukrs TYPE c LENGTH 4,
         hkont TYPE c LENGTH 10,
         waers TYPE c LENGTH 5,
         gjahr TYPE c LENGTH 4,
         belnr TYPE c LENGTH 10,
         buzei TYPE c LENGTH 3,
         budat TYPE d,
         sgtxt TYPE c LENGTH 40,
         wrbtr TYPE p LENGTH 12 DECIMALS 0,
       END OF ty_fi_detail.

DATA: gt_balance TYPE STANDARD TABLE OF ty_fi_balance,
      gs_balance TYPE ty_fi_balance,
      gt_item    TYPE STANDARD TABLE OF ty_fi_detail,
      gs_item    TYPE ty_fi_detail.

DATA: gt_fcat   TYPE slis_t_fieldcat_alv,
      gs_fcat   TYPE slis_fieldcat_alv,
      gs_layout TYPE slis_layout_alv,
      gs_key    TYPE slis_keyinfo_alv,
      gt_events TYPE slis_t_event,
      gs_event  TYPE slis_alv_event.

DATA: gv_total     TYPE p LENGTH 12 DECIMALS 0,
      gv_open      TYPE p LENGTH 12 DECIMALS 0,
      gv_items     TYPE i,
      gv_accounts  TYPE i,
      gv_companies TYPE i,
      gv_last_buk  TYPE c LENGTH 4.

FIELD-SYMBOLS: <ls_balance> TYPE ty_fi_balance.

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

  tit1 = '결산잔액 및 미결항목 통합 조회'.
  lbl1 = '결산 기준일'.
  lbl2 = '회사코드'.
  lbl3 = 'G/L 계정'.

*---------------------------------------------------------------------*
* Main Process
*---------------------------------------------------------------------*

START-OF-SELECTION.

  IF p_date <> '20261130'.
    MESSAGE '조회 가능한 결산 기준일은 2026.11.30입니다.'
      TYPE 'I'.
    RETURN.
  ENDIF.

  PERFORM load_demo_data.
  PERFORM generate_extra_data.
  PERFORM filter_data.
  PERFORM calculate_summary.

  IF gt_balance IS INITIAL.
    MESSAGE '조회 결과가 없습니다.' TYPE 'I'.
    RETURN.
  ENDIF.

  PERFORM display_integrated.

*---------------------------------------------------------------------*
* Add Balance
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
  gs_item-sgtxt = pv_text.
  gs_item-wrbtr = pv_amt.

  APPEND gs_item TO gt_item.

ENDFORM.

*---------------------------------------------------------------------*
* Original Demo Data
*---------------------------------------------------------------------*

FORM load_demo_data.

  CLEAR: gt_balance, gt_item.

* Company 1000 - Balance

  PERFORM add_balance USING
    '1000' '210100' '미지급비용' 10500000.

  PERFORM add_balance USING
    '1000' '210200' '예수금' 0.

  PERFORM add_balance USING
    '1000' '210300' '미지급금' 24800000.

  PERFORM add_balance USING
    '1000' '210400' '선수금' 15000000.

* Company 2000 - Balance

  PERFORM add_balance USING
    '2000' '210100' '미지급비용' 3200000.

  PERFORM add_balance USING
    '2000' '210300' '미지급금' 18600000.

  PERFORM add_balance USING
    '2000' '210400' '선수금' 12000000.

* Company 3000 - Balance

  PERFORM add_balance USING
    '3000' '210100' '미지급비용' 8700000.

  PERFORM add_balance USING
    '3000' '210200' '예수금' 4500000.

  PERFORM add_balance USING
    '3000' '210300' '미지급금' 32500000.

* Company 1000 - Open Items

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

* Company 2000 - Open Items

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

* Company 3000 - Open Items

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
* Generate Additional Demo Data
* 30 Balance Rows / 132 Open Items
*---------------------------------------------------------------------*

FORM generate_extra_data.

  DATA: lv_company TYPE i,
        lv_account TYPE i,
        lv_index   TYPE i,
        lv_seq     TYPE i,
        lv_count   TYPE i,
        lv_amount  TYPE i,
        lv_total   TYPE i,
        lv_docnum  TYPE n LENGTH 10,
        lv_bukrs   TYPE n LENGTH 4,
        lv_hkont   TYPE n LENGTH 6,
        lv_name    TYPE c LENGTH 30,
        lv_text    TYPE c LENGTH 40,
        lv_date    TYPE d,
        lv_day     TYPE i,
        lv_variant TYPE i.

  CLEAR lv_index.
  lv_seq = 1900090000.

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

*     Account Description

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

*     12 x 5 + 18 x 4 = 132 Items

      IF lv_index <= 12.
        lv_count = 5.
      ELSE.
        lv_count = 4.
      ENDIF.

      CLEAR lv_total.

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

*       Document Number

        ADD 1 TO lv_seq.
        lv_docnum = lv_seq.

*       Amount - Same Formula as Before

        lv_amount = ( lv_company * 13
                    + lv_account * 7
                    + sy-index * 3 ) * 100000.

*       Posting Date

        lv_day = ( lv_index + sy-index * 3 )
                 MOD 30.

        lv_date = '20261101'.
        lv_date = lv_date + lv_day.

*       Open Item

        CLEAR gs_item.

        gs_item-bukrs = lv_bukrs.
        gs_item-hkont = lv_hkont.
        gs_item-waers = 'KRW'.
        gs_item-gjahr = '2026'.
        gs_item-belnr = lv_docnum.
        gs_item-buzei = '001'.
        gs_item-budat = lv_date.
        gs_item-sgtxt = lv_text.
        gs_item-wrbtr = lv_amount.

        APPEND gs_item TO gt_item.

        ADD lv_amount TO lv_total.

      ENDDO.

*     Balance Row

      CLEAR gs_balance.

      gs_balance-bukrs   = lv_bukrs.
      gs_balance-hkont   = lv_hkont.
      gs_balance-txt50   = lv_name.
      gs_balance-waers   = 'KRW'.
      gs_balance-balance = lv_total.

      APPEND gs_balance TO gt_balance.

    ENDDO.

  ENDDO.

ENDFORM.

*---------------------------------------------------------------------*
* Filter Data
*---------------------------------------------------------------------*

FORM filter_data.

  IF p_bukrs IS NOT INITIAL.
    DELETE gt_balance WHERE bukrs <> p_bukrs.
    DELETE gt_item WHERE bukrs <> p_bukrs.
  ENDIF.

  IF p_hkont IS NOT INITIAL.
    DELETE gt_balance WHERE hkont <> p_hkont.
    DELETE gt_item WHERE hkont <> p_hkont.
  ENDIF.

  SORT gt_balance BY bukrs hkont waers.
  SORT gt_item BY bukrs hkont waers budat belnr.

ENDFORM.

*---------------------------------------------------------------------*
* Calculate Summary
*---------------------------------------------------------------------*

FORM calculate_summary.

  CLEAR: gv_total,
         gv_open,
         gv_items,
         gv_accounts,
         gv_companies,
         gv_last_buk.

  DESCRIBE TABLE gt_balance LINES gv_accounts.
  DESCRIBE TABLE gt_item LINES gv_items.

  LOOP AT gt_item INTO gs_item.

    ADD gs_item-wrbtr TO gv_open.

  ENDLOOP.

  LOOP AT gt_balance ASSIGNING <ls_balance>.

    ADD <ls_balance>-balance TO gv_total.

    IF gv_last_buk <> <ls_balance>-bukrs.

      ADD 1 TO gv_companies.
      gv_last_buk = <ls_balance>-bukrs.

    ENDIF.

    CLEAR <ls_balance>-cnt.
    CLEAR <ls_balance>-expand.
    <ls_balance>-rowcolor = 'C110'.

*   Match Company Code / Account / Currency

    LOOP AT gt_item INTO gs_item
      WHERE bukrs = <ls_balance>-bukrs
        AND hkont = <ls_balance>-hkont
        AND waers = <ls_balance>-waers.

      ADD 1 TO <ls_balance>-cnt.

    ENDLOOP.

*   Initially collapsed

    CLEAR <ls_balance>-expand.

  ENDLOOP.

ENDFORM.

*---------------------------------------------------------------------*
* ALV Header
*---------------------------------------------------------------------*

FORM top_of_page.

  DATA: lt_header TYPE slis_t_listheader,
        ls_header TYPE slis_listheader,
        lv_total  TYPE c LENGTH 25,
        lv_open   TYPE c LENGTH 25,
        lv_count  TYPE c LENGTH 10,
        lv_comp   TYPE c LENGTH 10,
        lv_acc    TYPE c LENGTH 10,
        lv_buk    TYPE c LENGTH 10,
        lv_hkont  TYPE c LENGTH 10.

  WRITE gv_total TO lv_total DECIMALS 0.
  WRITE gv_open TO lv_open DECIMALS 0.
  WRITE gv_items TO lv_count.
  WRITE gv_companies TO lv_comp.
  WRITE gv_accounts TO lv_acc.

  CONDENSE: lv_total,
            lv_open,
            lv_count,
            lv_comp,
            lv_acc.

  lv_buk = p_bukrs.
  lv_hkont = p_hkont.

  IF lv_buk IS INITIAL.
    lv_buk = '전체'.
  ENDIF.

  IF lv_hkont IS INITIAL.
    lv_hkont = '전체'.
  ENDIF.

* Report Title

  CLEAR ls_header.
  ls_header-typ = 'H'.
  ls_header-info = '결산잔액 및 미결항목 통합 조회'.
  APPEND ls_header TO lt_header.

* Closing Date

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '결산 기준일'.
  ls_header-info = '2026.11.30'.
  APPEND ls_header TO lt_header.

* Selection Criteria

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '조회 조건'.

  CONCATENATE
    '회사코드:' lv_buk
    '/ G/L 계정:' lv_hkont
    '/ KRW'
    INTO ls_header-info
    SEPARATED BY space.

  APPEND ls_header TO lt_header.

* Integrated Summary

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '통합 조회 현황'.
  CONCATENATE '법인' lv_comp '개 / 잔액' lv_acc
    '행 / 미결 전표' lv_count '건'
    INTO ls_header-info SEPARATED BY space.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '결산잔액 합계'.
  CONCATENATE lv_total 'KRW'
    INTO ls_header-info SEPARATED BY space.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'S'.
  ls_header-key = '미결금액 합계'.
  CONCATENATE lv_open 'KRW'
    INTO ls_header-info SEPARATED BY space.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ = 'A'.
  ls_header-info = '계정별 잔액을 펼쳐 상세 미결 전표를 확인할 수 있습니다.'.
  APPEND ls_header TO lt_header.

  CALL FUNCTION 'REUSE_ALV_COMMENTARY_WRITE'
    EXPORTING
      it_list_commentary = lt_header.

ENDFORM.

*---------------------------------------------------------------------*
* ALV Field Catalog
*---------------------------------------------------------------------*

FORM add_field USING pv_table  TYPE c
                     pv_field  TYPE c
                     pv_text   TYPE c
                     pv_length TYPE i.

  CLEAR gs_fcat.

  gs_fcat-tabname      = pv_table.
  gs_fcat-fieldname    = pv_field.
  gs_fcat-seltext_l    = pv_text.
  gs_fcat-seltext_m    = pv_text.
  gs_fcat-seltext_s    = pv_text.
  gs_fcat-reptext_ddic = pv_text.
  gs_fcat-outputlen    = pv_length.

  CASE pv_field.

    WHEN 'BALANCE' OR 'WRBTR'.

      gs_fcat-emphasize = 'C110'.

      gs_fcat-just         = 'R'.
      gs_fcat-decimals_out = '0'.
      gs_fcat-datatype     = 'DEC'.
      gs_fcat-inttype      = 'P'.
      gs_fcat-intlen       = 12.

    WHEN 'CNT'.

      gs_fcat-just     = 'R'.
      gs_fcat-datatype = 'INT4'.
      gs_fcat-inttype  = 'I'.
      gs_fcat-intlen   = 4.
      gs_fcat-no_zero  = space.

    WHEN 'BUDAT'.

      gs_fcat-datatype = 'DATS'.
      gs_fcat-inttype  = 'D'.

    WHEN OTHERS.

      gs_fcat-datatype = 'CHAR'.
      gs_fcat-inttype  = 'C'.

  ENDCASE.

  IF pv_table = 'GT_BALANCE'.
    gs_fcat-emphasize = 'C110'.
  ENDIF.

  APPEND gs_fcat TO gt_fcat.

ENDFORM.

*---------------------------------------------------------------------*
* Header Field Catalog - Balance
*---------------------------------------------------------------------*

FORM balance_fields.

  PERFORM add_field USING
    'GT_BALANCE' 'BUKRS' '회사코드' 10.

  PERFORM add_field USING
    'GT_BALANCE' 'HKONT' 'G/L 계정' 12.

  PERFORM add_field USING
    'GT_BALANCE' 'TXT50' '계정명' 20.

  PERFORM add_field USING
    'GT_BALANCE' 'BALANCE' '결산잔액' 18.

  PERFORM add_field USING
    'GT_BALANCE' 'WAERS' '통화' 6.

  PERFORM add_field USING
    'GT_BALANCE' 'CNT' '미결 건수' 10.

ENDFORM.

*---------------------------------------------------------------------*
* Detail Field Catalog - Open Items
*---------------------------------------------------------------------*

FORM item_fields.

  PERFORM add_field USING
    'GT_ITEM' 'GJAHR' '회계연도' 10.

  PERFORM add_field USING
    'GT_ITEM' 'BELNR' '전표번호' 14.

  PERFORM add_field USING
    'GT_ITEM' 'BUZEI' '항목' 6.

  PERFORM add_field USING
    'GT_ITEM' 'BUDAT' '전기일' 12.

  PERFORM add_field USING
    'GT_ITEM' 'SGTXT' '적요' 30.

  PERFORM add_field USING
    'GT_ITEM' 'WRBTR' '미결금액' 18.

ENDFORM.

*---------------------------------------------------------------------*
* AFTER - Integrated Closing Statement
*---------------------------------------------------------------------*

FORM display_integrated.

  CLEAR: gt_fcat,
         gs_layout,
         gs_key,
         gt_events.

  PERFORM balance_fields.
  PERFORM item_fields.

* Hierarchical Key 1 - Company Code

  gs_key-header01 = 'BUKRS'.
  gs_key-item01   = 'BUKRS'.

* Hierarchical Key 2 - G/L Account

  gs_key-header02 = 'HKONT'.
  gs_key-item02   = 'HKONT'.

* Hierarchical Key 3 - Currency

  gs_key-header03 = 'WAERS'.
  gs_key-item03   = 'WAERS'.

* Hierarchical Layout

  gs_layout-zebra = 'X'.
  gs_layout-info_fieldname = 'ROWCOLOR'.
  gs_layout-expand_fieldname = 'EXPAND'.

* Header Event

  CLEAR gs_event.

  gs_event-name = 'TOP_OF_PAGE'.
  gs_event-form = 'TOP_OF_PAGE'.

  APPEND gs_event TO gt_events.

* Display Integrated ALV

  CALL FUNCTION 'REUSE_ALV_HIERSEQ_LIST_DISPLAY'
    EXPORTING
      i_callback_program = sy-repid
      is_layout          = gs_layout
      it_fieldcat        = gt_fcat
      it_events          = gt_events
      i_tabname_header   = 'GT_BALANCE'
      i_tabname_item     = 'GT_ITEM'
      is_keyinfo         = gs_key
    TABLES
      t_outtab_header    = gt_balance
      t_outtab_item      = gt_item
    EXCEPTIONS
      program_error      = 1
      OTHERS             = 2.

  IF sy-subrc <> 0.

    MESSAGE 'Hierarchical ALV error.' TYPE 'I'.

  ENDIF.

ENDFORM.