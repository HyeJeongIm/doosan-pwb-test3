import java.text.DecimalFormat;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/*---------------------------------------------------------------------*
 * SCTASK-001 : FI Open Item Inquiry
 * BEFORE - Sample Demo Data Only
 * Java port of ABAP report ZFI_OPEN_ITEMS
 *
 *   ABAP                          Java
 *   ---------------------------   ----------------------------------
 *   SELECTION-SCREEN / PARAMETERS command-line options (--date ...)
 *   INITIALIZATION                initialization()
 *   START-OF-SELECTION            startOfSelection()
 *   FORM xxx                      method xxx()
 *   REUSE_ALV_GRID_DISPLAY        console grid (displayAlv)
 *   REUSE_ALV_COMMENTARY_WRITE    console header (topOfPage)
 *
 * Run (Java 11+):
 *   java ZFI_OPEN_ITEMS.java
 *   java ZFI_OPEN_ITEMS.java --date 20261130 --bukrs 1000 --hkont 210300
 *---------------------------------------------------------------------*/
public class ZFI_OPEN_ITEMS {

    /*-----------------------------------------------------------------*
     * Data Structures
     *-----------------------------------------------------------------*/

    /** TYPES ty_fi_open_item */
    static class OpenItem {
        String bukrs;     // c LENGTH 4
        String hkont;     // c LENGTH 10
        String waers;     // c LENGTH 5
        String gjahr;     // c LENGTH 4
        String belnr;     // c LENGTH 10
        String buzei;     // c LENGTH 3
        LocalDate budat;  // d
        LocalDate bldat;  // d
        String blart;     // c LENGTH 2
        String sgtxt;     // c LENGTH 40
        long wrbtr;       // p LENGTH 12 DECIMALS 0
    }

    /** slis_fieldcat_alv (fields used by this report) */
    static class FieldCat {
        String fieldname;
        String seltext;
        int outputlen;
        boolean rightJustify;
        boolean doSum;
    }

    static final String DEMO_DATE = "20261130";
    static final DateTimeFormatter YYYYMMDD = DateTimeFormatter.ofPattern("yyyyMMdd");
    static final DateTimeFormatter DISPLAY_DATE = DateTimeFormatter.ofPattern("yyyy.MM.dd");

    // PARAMETERS
    String pDate = DEMO_DATE;   // TYPE d DEFAULT '20261130' OBLIGATORY
    String pBukrs = "";         // TYPE c LENGTH 4
    String pHkont = "";         // TYPE c LENGTH 10

    // Selection screen texts
    String tit1;
    String lbl1;
    String lbl2;
    String lbl3;

    // DATA
    final List<OpenItem> gtItem = new ArrayList<>();
    final List<FieldCat> gtFcat = new ArrayList<>();
    long gvTotal;
    int gvRows;

    public static void main(String[] args) {
        ZFI_OPEN_ITEMS report = new ZFI_OPEN_ITEMS();
        report.initialization();
        if (!report.readSelectionScreen(args)) {
            return;
        }
        report.startOfSelection();
    }

    /*-----------------------------------------------------------------*
     * Initialization
     *-----------------------------------------------------------------*/

    void initialization() {
        tit1 = "법인별 미결항목 조회";
        lbl1 = "결산 기준일";
        lbl2 = "회사코드";
        lbl3 = "G/L 계정";
    }

    /*-----------------------------------------------------------------*
     * Selection Screen (command-line options)
     *-----------------------------------------------------------------*/

    boolean readSelectionScreen(String[] args) {
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            String key = arg;
            String value = null;

            int eq = arg.indexOf('=');
            if (eq > 0) {
                key = arg.substring(0, eq);
                value = arg.substring(eq + 1);
            } else if (i + 1 < args.length && !args[i + 1].startsWith("--")) {
                value = args[++i];
            }

            switch (key) {
                case "--date":
                    pDate = value == null ? "" : value.trim();
                    break;
                case "--bukrs":
                    pBukrs = value == null ? "" : value.trim().toUpperCase();
                    break;
                case "--hkont":
                    pHkont = value == null ? "" : value.trim().toUpperCase();
                    break;
                case "--help":
                case "-h":
                    printSelectionScreen();
                    return false;
                default:
                    System.out.println("Unknown option: " + arg);
                    printSelectionScreen();
                    return false;
            }
        }

        // OBLIGATORY / TYPE d check
        if (!pDate.matches("\\d{8}")) {
            System.out.println("[E] " + lbl1 + ": YYYYMMDD 형식으로 입력하세요.");
            return false;
        }
        return true;
    }

    void printSelectionScreen() {
        System.out.println("[" + tit1 + "]");
        System.out.println("  --date  YYYYMMDD   " + lbl1 + " (필수, 기본값 " + DEMO_DATE + ")");
        System.out.println("  --bukrs XXXX       " + lbl2);
        System.out.println("  --hkont XXXXXX     " + lbl3);
    }

    /*-----------------------------------------------------------------*
     * Main Process
     *-----------------------------------------------------------------*/

    void startOfSelection() {
        if (!DEMO_DATE.equals(pDate)) {
            message("Demo data: 2026.11.30 only.");
            return;
        }

        loadOpenItems();
        generateOpenItems();
        filterData();
        calculateTotal();
        displayAlv();
    }

    /*-----------------------------------------------------------------*
     * Add Open Item
     *-----------------------------------------------------------------*/

    void addItem(String bukrs, String hkont, String belnr,
                 String date, String text, long amt) {
        OpenItem gsItem = new OpenItem();
        gsItem.bukrs = bukrs;
        gsItem.hkont = hkont;
        gsItem.waers = "KRW";
        gsItem.gjahr = "2026";
        gsItem.belnr = belnr;
        gsItem.buzei = "001";
        gsItem.budat = LocalDate.parse(date, YYYYMMDD);
        gsItem.bldat = gsItem.budat.minusDays(1);
        gsItem.blart = "SA";
        gsItem.sgtxt = text;
        gsItem.wrbtr = amt;
        gtItem.add(gsItem);
    }

    /*-----------------------------------------------------------------*
     * Original Sample Items - 18 Records
     *-----------------------------------------------------------------*/

    void loadOpenItems() {
        gtItem.clear();

        // Company 1000
        addItem("1000", "210100", "1900010211", "20261118", "11월 운송비", 7000000);
        addItem("1000", "210100", "1900010234", "20261125", "11월 용역비", 3500000);
        addItem("1000", "210300", "1900010311", "20261120", "설비 유지보수", 14800000);
        addItem("1000", "210300", "1900010312", "20261123", "자재 구매", 6000000);
        addItem("1000", "210300", "1900010313", "20261127", "시스템 운영비", 4000000);
        addItem("1000", "210400", "1900010411", "20261115", "계약 선수금", 10000000);
        addItem("1000", "210400", "1900010412", "20261126", "납품 선수금", 5000000);

        // Company 2000
        addItem("2000", "210100", "1900020110", "20261121", "11월 외주비", 3200000);
        addItem("2000", "210300", "1900020311", "20261119", "부품 구매", 12000000);
        addItem("2000", "210300", "1900020312", "20261128", "장비 임차료", 4600000);
        addItem("2000", "210300", "1900020313", "20261129", "유지보수비", 2000000);
        addItem("2000", "210400", "1900020411", "20261125", "계약 선수금", 8000000);
        addItem("2000", "210400", "1900020412", "20261127", "납품 선수금", 4000000);

        // Company 3000
        addItem("3000", "210100", "1900030111", "20261120", "물류비", 5200000);
        addItem("3000", "210100", "1900030112", "20261126", "시설 관리비", 3500000);
        addItem("3000", "210200", "1900030211", "20261130", "원천세 예수금", 4500000);
        addItem("3000", "210300", "1900030311", "20261122", "설비 구매", 25000000);
        addItem("3000", "210300", "1900030312", "20261129", "외주 정산", 7500000);
    }

    /*-----------------------------------------------------------------*
     * Generate Additional Sample Items - 132 Records
     *-----------------------------------------------------------------*/

    void generateOpenItems() {
        long lvSeq = 1900090000L;
        int lvIndex = 0;

        for (int lvCompany = 1; lvCompany <= 5; lvCompany++) {

            String lvBukrs = String.format("%04d", lvCompany * 1000);

            for (int lvAccount = 1; lvAccount <= 8; lvAccount++) {

                String lvHkont = String.format("%06d", 210000 + lvAccount * 100);

                // Preserve original sample accounts.
                if (lvCompany == 1 && lvAccount <= 4) {
                    continue;
                }

                if (lvCompany == 2
                        && (lvAccount == 1 || lvAccount == 3 || lvAccount == 4)) {
                    continue;
                }

                if (lvCompany == 3 && lvAccount <= 3) {
                    continue;
                }

                lvIndex++;

                int lvCount = lvIndex <= 12 ? 5 : 4;

                for (int idx = 1; idx <= lvCount; idx++) {

                    int lvVariant = idx % 5;
                    String lvText = itemText(lvAccount, lvVariant);

                    lvSeq++;
                    String lvDocnum = String.format("%010d", lvSeq);

                    long lvAmount = (lvCompany * 13L
                                   + lvAccount * 7L
                                   + idx * 3L) * 100000L;

                    int lvDay = (lvIndex + idx * 3) % 30;

                    LocalDate lvDate = LocalDate.of(2026, 11, 1).plusDays(lvDay);

                    OpenItem gsItem = new OpenItem();
                    gsItem.bukrs = lvBukrs;
                    gsItem.hkont = lvHkont;
                    gsItem.waers = "KRW";
                    gsItem.gjahr = "2026";
                    gsItem.belnr = lvDocnum;
                    gsItem.buzei = "001";
                    gsItem.budat = lvDate;
                    gsItem.bldat = lvDate.minusDays(1);
                    gsItem.blart = "SA";
                    gsItem.sgtxt = lvText;
                    gsItem.wrbtr = lvAmount;
                    gtItem.add(gsItem);
                }
            }
        }
    }

    static String itemText(int account, int variant) {
        switch (account) {
            case 1:
                switch (variant) {
                    case 1: return "11월 물류비";
                    case 2: return "시설 관리 용역비";
                    case 3: return "시스템 운영비";
                    case 4: return "외주 인건비";
                    default: return "전력 사용료";
                }
            case 2:
                switch (variant) {
                    case 1: return "급여 원천세";
                    case 2: return "사회보험 예수금";
                    case 3: return "기타 공제금";
                    case 4: return "지방소득세 예수금";
                    default: return "원천징수 정산";
                }
            case 3:
                switch (variant) {
                    case 1: return "생산설비 구매";
                    case 2: return "원자재 구매대금";
                    case 3: return "부품 공급대금";
                    case 4: return "장비 임차료";
                    default: return "유지보수 계약금";
                }
            case 4:
                switch (variant) {
                    case 1: return "프로젝트 계약 선수금";
                    case 2: return "제품 납품 선수금";
                    case 3: return "설비 공급 선수금";
                    case 4: return "용역 계약 선수금";
                    default: return "수주 계약 선수금";
                }
            case 5:
                return "11월 세금 정산";
            case 6:
                return "법인세 결산 조정";
            case 7:
                return "매출 부가세 정산";
            case 8:
                switch (variant) {
                    case 1: return "기타 계약 채무";
                    case 2: return "보증금 정산";
                    case 3: return "미지급 정산금";
                    case 4: return "사업비 정산";
                    default: return "기타 유동부채";
                }
            default:
                return "";
        }
    }

    /*-----------------------------------------------------------------*
     * Filter Data
     *-----------------------------------------------------------------*/

    void filterData() {
        if (!pBukrs.isEmpty()) {
            gtItem.removeIf(i -> !i.bukrs.equals(pBukrs));
        }

        if (!pHkont.isEmpty()) {
            gtItem.removeIf(i -> !i.hkont.equals(pHkont));
        }

        // SORT gt_item BY budat DESCENDING bukrs belnr.
        gtItem.sort(Comparator
                .comparing((OpenItem i) -> i.budat, Comparator.reverseOrder())
                .thenComparing(i -> i.bukrs)
                .thenComparing(i -> i.belnr));
    }

    /*-----------------------------------------------------------------*
     * Calculate Total
     *-----------------------------------------------------------------*/

    void calculateTotal() {
        gvTotal = 0;
        gvRows = gtItem.size();

        for (OpenItem i : gtItem) {
            gvTotal += i.wrbtr;
        }
    }

    /*-----------------------------------------------------------------*
     * ALV Header
     *-----------------------------------------------------------------*/

    void topOfPage() {
        String lvTotal = new DecimalFormat("#,##0").format(gvTotal);
        String lvRows = String.valueOf(gvRows);
        String lvBukrs = pBukrs.isEmpty() ? "전체" : pBukrs;
        String lvHkont = pHkont.isEmpty() ? "전체" : pHkont;

        // typ = 'H'
        System.out.println(tit1);
        // typ = 'S'
        System.out.println("  " + "결산 기준일" + " : " + "2026.11.30");
        System.out.println("  " + "조회 조건" + " : "
                + "회사코드: " + lvBukrs + " / G/L 계정: " + lvHkont + " / KRW");
        System.out.println("  " + "미결 전표" + " : " + lvRows + "건");
        System.out.println("  " + "미결금액 합계" + " : " + lvTotal + " KRW");
        // typ = 'A'
        System.out.println("결산 기준일 현재 미결 상태인 회계 전표 내역");
        System.out.println();
    }

    /*-----------------------------------------------------------------*
     * ALV Field Catalog
     *-----------------------------------------------------------------*/

    void addField(String field, String text, int len) {
        FieldCat gsFcat = new FieldCat();
        gsFcat.fieldname = field;
        gsFcat.seltext = text;
        gsFcat.outputlen = len;

        if ("WRBTR".equals(field)) {
            gsFcat.rightJustify = true;
            gsFcat.doSum = true;
        }

        gtFcat.add(gsFcat);
    }

    String fieldValue(OpenItem i, String fieldname) {
        switch (fieldname) {
            case "BUKRS": return i.bukrs;
            case "HKONT": return i.hkont;
            case "GJAHR": return i.gjahr;
            case "BELNR": return i.belnr;
            case "BUZEI": return i.buzei;
            case "BLART": return i.blart;
            case "BUDAT": return i.budat.format(DISPLAY_DATE);
            case "BLDAT": return i.bldat.format(DISPLAY_DATE);
            case "SGTXT": return i.sgtxt;
            case "WRBTR": return new DecimalFormat("#,##0").format(i.wrbtr);
            case "WAERS": return i.waers;
            default: return "";
        }
    }

    /*-----------------------------------------------------------------*
     * Display Open Item ALV
     *-----------------------------------------------------------------*/

    void displayAlv() {
        if (gtItem.isEmpty()) {
            message("미결항목이 없습니다.");
            return;
        }

        gtFcat.clear();

        addField("BUKRS", "회사코드", 10);
        addField("HKONT", "G/L 계정", 12);
        addField("GJAHR", "회계연도", 10);
        addField("BELNR", "전표번호", 14);
        addField("BUZEI", "항목", 6);
        addField("BLART", "전표유형", 10);
        addField("BUDAT", "전기일", 12);
        addField("BLDAT", "증빙일", 12);
        addField("SGTXT", "적요", 30);
        addField("WRBTR", "미결금액", 18);
        addField("WAERS", "통화", 6);

        topOfPage();

        int width = 1;
        for (FieldCat f : gtFcat) {
            width += f.outputlen + 3;
        }
        String line = "-".repeat(width);

        // i_grid_title
        System.out.println(tit1);
        System.out.println(line);

        StringBuilder head = new StringBuilder("|");
        for (FieldCat f : gtFcat) {
            head.append(' ').append(pad(f.seltext, f.outputlen, f.rightJustify)).append(" |");
        }
        System.out.println(head);
        System.out.println(line);

        for (OpenItem i : gtItem) {
            StringBuilder row = new StringBuilder("|");
            for (FieldCat f : gtFcat) {
                row.append(' ').append(pad(fieldValue(i, f.fieldname), f.outputlen, f.rightJustify)).append(" |");
            }
            System.out.println(row);
        }
        System.out.println(line);

        // do_sum = 'X' total line
        StringBuilder sum = new StringBuilder("|");
        boolean first = true;
        for (FieldCat f : gtFcat) {
            String value = "";
            if (f.doSum) {
                value = new DecimalFormat("#,##0").format(gvTotal);
            } else if (first) {
                value = "합계";
            }
            first = false;
            sum.append(' ').append(pad(value, f.outputlen, f.rightJustify)).append(" |");
        }
        System.out.println(sum);
        System.out.println(line);
    }

    /*-----------------------------------------------------------------*
     * Utilities
     *-----------------------------------------------------------------*/

    /** MESSAGE ... TYPE 'I' */
    static void message(String text) {
        System.out.println("[I] " + text);
    }

    /** Pads text to the given display width (Korean characters count as 2). */
    static String pad(String text, int len, boolean right) {
        String s = text == null ? "" : text;
        int w = displayWidth(s);
        while (w > len && !s.isEmpty()) {
            s = s.substring(0, s.length() - 1);
            w = displayWidth(s);
        }
        String spaces = " ".repeat(len - w);
        return right ? spaces + s : s + spaces;
    }

    static int displayWidth(String s) {
        int w = 0;
        for (int i = 0; i < s.length(); ) {
            int cp = s.codePointAt(i);
            w += isWide(cp) ? 2 : 1;
            i += Character.charCount(cp);
        }
        return w;
    }

    static boolean isWide(int cp) {
        return (cp >= 0x1100 && cp <= 0x115F)
            || (cp >= 0x2E80 && cp <= 0xA4CF && cp != 0x303F)
            || (cp >= 0xAC00 && cp <= 0xD7A3)
            || (cp >= 0xF900 && cp <= 0xFAFF)
            || (cp >= 0xFE30 && cp <= 0xFE4F)
            || (cp >= 0xFF00 && cp <= 0xFF60)
            || (cp >= 0xFFE0 && cp <= 0xFFE6);
    }
}
