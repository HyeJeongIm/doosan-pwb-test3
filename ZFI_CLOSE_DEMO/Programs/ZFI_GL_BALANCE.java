import java.text.DecimalFormat;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/*---------------------------------------------------------------------*
 * SCTASK-001 : FI G/L Balance Inquiry
 * Java port of ABAP report ZFI_GL_BALANCE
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
 *   java ZFI_GL_BALANCE.java
 *   java ZFI_GL_BALANCE.java --date 20261130 --bukrs 1000 --hkont 210100
 *---------------------------------------------------------------------*/
public class ZFI_GL_BALANCE {

    /*-----------------------------------------------------------------*
     * Data Structures
     *-----------------------------------------------------------------*/

    /** TYPES ty_balance */
    static class Balance {
        String bukrs;   // c LENGTH 4
        String hkont;   // c LENGTH 10
        String txt50;   // c LENGTH 30
        long balance;   // p LENGTH 12 DECIMALS 0
        String waers;   // c LENGTH 5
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
    final List<Balance> gtBalance = new ArrayList<>();
    final List<FieldCat> gtFcat = new ArrayList<>();
    long gvTotal;
    int gvRows;

    public static void main(String[] args) {
        ZFI_GL_BALANCE report = new ZFI_GL_BALANCE();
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
        tit1 = "계정별 잔액 조회";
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

        loadBalanceData();
        filterData();
        calculateTotal();
        displayAlv();
    }

    /*-----------------------------------------------------------------*
     * Sample Balance Data
     *-----------------------------------------------------------------*/

    void addBalance(String bukrs, String hkont, String name, long amt) {
        Balance gsBalance = new Balance();
        gsBalance.bukrs = bukrs;
        gsBalance.hkont = hkont;
        gsBalance.txt50 = name;
        gsBalance.balance = amt;
        gsBalance.waers = "KRW";
        gtBalance.add(gsBalance);
    }

    void loadBalanceData() {
        gtBalance.clear();

        addBalance("1000", "210100", "미지급비용", 10500000);
        addBalance("1000", "210200", "예수금", 0);
        addBalance("1000", "210300", "미지급금", 24800000);
        addBalance("1000", "210400", "선수금", 15000000);
        addBalance("2000", "210100", "미지급비용", 3200000);
        addBalance("2000", "210300", "미지급금", 18600000);
        addBalance("2000", "210400", "선수금", 12000000);
        addBalance("3000", "210100", "미지급비용", 8700000);
        addBalance("3000", "210200", "예수금", 4500000);
        addBalance("3000", "210300", "미지급금", 32500000);

        int lvIndex = 0;

        for (int lvCompany = 1; lvCompany <= 5; lvCompany++) {

            String lvBukrs = String.format("%04d", lvCompany * 1000);

            for (int lvAccount = 1; lvAccount <= 8; lvAccount++) {

                String lvHkont = String.format("%06d", 210000 + lvAccount * 100);

                // READ TABLE gt_balance TRANSPORTING NO FIELDS WITH KEY ...
                boolean exists = false;
                for (Balance b : gtBalance) {
                    if (b.bukrs.equals(lvBukrs) && b.hkont.equals(lvHkont)) {
                        exists = true;
                        break;
                    }
                }
                if (exists) {
                    continue;
                }

                String lvName;
                switch (lvAccount) {
                    case 1: lvName = "미지급비용"; break;
                    case 2: lvName = "예수금"; break;
                    case 3: lvName = "미지급금"; break;
                    case 4: lvName = "선수금"; break;
                    case 5: lvName = "미지급세금"; break;
                    case 6: lvName = "미지급법인세"; break;
                    case 7: lvName = "부가세예수금"; break;
                    default: lvName = "기타유동부채"; break;
                }

                lvIndex++;

                int lvCount = lvIndex <= 12 ? 5 : 4;

                long lvTotal = 0;
                for (int idx = 1; idx <= lvCount; idx++) {
                    long lvAmount = (lvCompany * 13L
                                   + lvAccount * 7L
                                   + idx * 3L) * 100000L;
                    lvTotal += lvAmount;
                }

                Balance gsBalance = new Balance();
                gsBalance.bukrs = lvBukrs;
                gsBalance.hkont = lvHkont;
                gsBalance.txt50 = lvName;
                gsBalance.balance = lvTotal;
                gsBalance.waers = "KRW";
                gtBalance.add(gsBalance);
            }
        }
    }

    /*-----------------------------------------------------------------*
     * Filter
     *-----------------------------------------------------------------*/

    void filterData() {
        if (!pBukrs.isEmpty()) {
            gtBalance.removeIf(b -> !b.bukrs.equals(pBukrs));
        }

        if (!pHkont.isEmpty()) {
            gtBalance.removeIf(b -> !b.hkont.equals(pHkont));
        }

        gtBalance.sort(Comparator
                .comparing((Balance b) -> b.bukrs)
                .thenComparing(b -> b.hkont));
    }

    void calculateTotal() {
        gvTotal = 0;
        gvRows = gtBalance.size();

        for (Balance b : gtBalance) {
            gvTotal += b.balance;
        }
    }

    /*-----------------------------------------------------------------*
     * ALV Header
     *-----------------------------------------------------------------*/

    void topOfPage() {
        String lvTotal = new DecimalFormat("#,##0").format(gvTotal);
        String lvRows = String.valueOf(gvRows);

        // typ = 'H'
        System.out.println(tit1);
        // typ = 'S'
        System.out.println("  " + "결산 기준일" + " : " + "2026.11.30");
        System.out.println("  " + "조회 건수" + " : " + lvRows + "행");
        System.out.println("  " + "결산잔액 합계" + " : " + lvTotal + " KRW");
        // typ = 'A'
        System.out.println("결산 기준일 현재 회사코드별 G/L 계정 잔액 현황");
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

        if ("BALANCE".equals(field)) {
            gsFcat.rightJustify = true;
            gsFcat.doSum = true;
        }

        gtFcat.add(gsFcat);
    }

    String fieldValue(Balance b, String fieldname) {
        switch (fieldname) {
            case "BUKRS": return b.bukrs;
            case "HKONT": return b.hkont;
            case "TXT50": return b.txt50;
            case "BALANCE": return new DecimalFormat("#,##0").format(b.balance);
            case "WAERS": return b.waers;
            default: return "";
        }
    }

    /*-----------------------------------------------------------------*
     * Display Balance ALV
     *-----------------------------------------------------------------*/

    void displayAlv() {
        if (gtBalance.isEmpty()) {
            message("조회 결과가 없습니다.");
            return;
        }

        gtFcat.clear();

        addField("BUKRS", "회사코드", 12);
        addField("HKONT", "G/L 계정", 14);
        addField("TXT50", "계정명", 24);
        addField("BALANCE", "결산잔액", 20);
        addField("WAERS", "통화", 8);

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

        for (Balance b : gtBalance) {
            StringBuilder row = new StringBuilder("|");
            for (FieldCat f : gtFcat) {
                row.append(' ').append(pad(fieldValue(b, f.fieldname), f.outputlen, f.rightJustify)).append(" |");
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
