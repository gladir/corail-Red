#!/usr/bin/env ruby
# encoding: binary
#
# @name: gwbasic.rb
# @author: Sylvain Maltais (support@gladir.com)
# @created: 2026
# @website(https://www.gladir.com/corail-red)
# @abstract(Target: Ruby)
#
# Toutes les chaînes sont traitées octet par octet (encodage binaire), comme
# dans la version Pascal de Corail.

VERSION_GWBASIC = '0.83'
MAX_LINE = 2000
MAX_FILE = 15
MAX_DIM = 8
MAX_FOR = 32
MAX_GOSUB = 100
MAX_WHILE = 32
MAX_PARM = 8
MAX_NUM = 1.701411834604692E+38

# Table des mots réservés : les index 1 à 116 correspondent aux jetons $81 à
# $F4 du GW-BASIC, 128 à 164 aux jetons $FF81 à $FFA5, 165 à 204 aux jetons
# $FE81 à $FEA8 et 205 à 215 aux jetons $FD81 à $FD8B.
KW = ['',
  'END', 'FOR', 'NEXT', 'DATA', 'INPUT', 'DIM', 'READ', 'LET', 'GOTO', 'RUN', 'IF', 'RESTORE',
  'GOSUB', 'RETURN', 'REM', 'STOP', 'PRINT', 'CLEAR', 'LIST', 'NEW', 'ON', 'WAIT', 'DEF', 'POKE',
  'CONT', '', '', 'OUT', 'LPRINT', 'LLIST', '', 'WIDTH', 'ELSE', 'TRON', 'TROFF', 'SWAP',
  'ERASE', 'EDIT', 'ERROR', 'RESUME', 'DELETE', 'AUTO', 'RENUM', 'DEFSTR', 'DEFINT', 'DEFSNG',
  'DEFDBL', 'LINE', 'WHILE', 'WEND', 'CALL', '', '', '', 'WRITE', 'OPTION', 'RANDOMIZE', 'OPEN',
  'CLOSE', 'LOAD', 'MERGE', 'SAVE', 'COLOR', 'CLS', 'MOTOR', 'BSAVE', 'BLOAD', 'SOUND', 'BEEP',
  'PSET', 'PRESET', 'SCREEN', 'KEY', 'LOCATE', '', 'TO', 'THEN', 'TAB(', 'STEP', 'USR', 'FN',
  'SPC(', 'NOT', 'ERL', 'ERR', 'STRING$', 'USING', 'INSTR', '', 'VARPTR', 'CSRLIN', 'POINT',
  'OFF', 'INKEY$', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', 'AND', 'OR',
  'XOR', 'EQV', 'IMP', 'MOD', '', 'HELP', 'SLEEP', 'CAT', 'CLR', 'LTRIM$', 'RTRIM$', 'TRIM$', '',
  '', '', '', 'LEFT$', 'RIGHT$', 'MID$', 'SGN', 'INT', 'ABS', 'SQR', 'RND', 'SIN', 'LOG', 'EXP',
  'COS', 'TAN', 'ATN', 'FRE', 'INP', 'POS', 'LEN', 'STR$', 'VAL', 'ASC', 'CHR$', 'PEEK',
  'SPACE$', 'OCT$', 'HEX$', 'LPOS', 'CINT', 'CSNG', 'CDBL', 'FIX', 'PEN', 'STICK', 'STRIG',
  'EOF', 'LOC', 'LOF', 'FILES', 'FIELD', 'SYSTEM', 'NAME', 'LSET', 'RSET', 'KILL', 'PUT', 'GET',
  'RESET', 'COMMON', 'CHAIN', 'DATE$', 'TIME$', 'PAINT', 'COM', 'CIRCLE', 'DRAW', 'PLAY',
  'TIMER', 'ERDEV', 'IOCTL', 'CHDIR', 'MKDIR', 'RMDIR', 'SHELL', 'ENVIRON', 'VIEW', 'WINDOW',
  'PMAP', 'PALETTE', 'LCOPY', 'CALLS', '', '', '', 'PCOPY', '', 'LOCK', 'UNLOCK', 'CVI', 'CVS',
  'CVD', 'MKI$', 'MKS$', 'MKD$', '', '', '', '', 'EXTERR'].freeze

# Messages d'erreur (numéros identiques à ceux du GW-BASIC)
ERRMSG = ['',
  'NEXT sans FOR', 'Erreur de syntaxe', 'RETURN sans GOSUB', 'Plus de DATA',
  'Appel de fonction illégal', 'Dépassement de capacité', 'Mémoire insuffisante',
  'Numéro de ligne indéfini', 'Indice hors limites', 'Définition en double', 'Division par zéro',
  'Illégal en mode direct', 'Types incompatibles', "Plus d'espace pour les chaînes",
  'Chaîne trop longue', 'Formule de chaîne trop complexe', 'Impossible de continuer',
  'Fonction utilisateur non définie', 'Pas de RESUME', 'RESUME sans erreur', '',
  'Opérande manquant', 'Débordement du tampon de ligne', 'Délai du périphérique dépassé',
  'Défaillance du périphérique', 'FOR sans NEXT', 'Plus de papier', '', 'WHILE sans WEND',
  'WEND sans WHILE', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '',
  'Débordement de FIELD', 'Erreur interne', 'Mauvais numéro de fichier', 'Fichier introuvable',
  'Mauvais mode de fichier', 'Fichier déjà ouvert', '', "Erreur d'E/S du périphérique",
  'Le fichier existe déjà', '', '', 'Disque plein', 'Lecture au-delà de la fin',
  "Mauvais numéro d'enregistrement", 'Mauvais nom de fichier', '',
  'Instruction directe dans le fichier', 'Trop de fichiers', 'Périphérique non disponible',
  'Débordement du tampon de communication', 'Permission refusée', 'Disque pas prêt',
  'Erreur de support du disque', 'Fonction avancée', 'Renommage entre disques',
  "Erreur d'accès chemin/fichier", 'Chemin introuvable'].freeze

K_END = 1; K_FOR = 2; K_NEXT = 3; K_DATA = 4; K_INPUT = 5; K_DIM = 6; K_READ = 7; K_LET = 8
K_GOTO = 9; K_RUN = 10; K_IF = 11; K_RESTORE = 12; K_GOSUB = 13; K_RETURN = 14; K_REM = 15
K_STOP = 16; K_PRINT = 17; K_CLEAR = 18; K_LIST = 19; K_NEW = 20; K_ON = 21; K_WAIT = 22
K_DEF = 23; K_POKE = 24; K_CONT = 25; K_OUT = 28; K_LPRINT = 29; K_LLIST = 30; K_WIDTH = 32
K_ELSE = 33; K_TRON = 34; K_TROFF = 35; K_SWAP = 36; K_ERASE = 37; K_EDIT = 38; K_ERROR = 39
K_RESUME = 40; K_DELETE = 41; K_AUTO = 42; K_RENUM = 43; K_DEFSTR = 44; K_DEFINT = 45
K_DEFSNG = 46; K_DEFDBL = 47; K_LINE = 48; K_WHILE = 49; K_WEND = 50; K_CALL = 51
K_WRITE = 55; K_OPTION = 56; K_RANDOMIZE = 57; K_OPEN = 58; K_CLOSE = 59; K_LOAD = 60
K_MERGE = 61; K_SAVE = 62; K_COLOR = 63; K_CLS = 64; K_MOTOR = 65; K_BSAVE = 66; K_BLOAD = 67
K_SOUND = 68; K_BEEP = 69; K_PSET = 70; K_PRESET = 71; K_SCREEN = 72; K_KEY = 73
K_LOCATE = 74; K_TO = 76; K_THEN = 77; K_TAB = 78; K_STEP = 79; K_USR = 80; K_FN = 81
K_SPC = 82; K_NOT = 83; K_ERL = 84; K_ERR = 85; K_STRING = 86; K_USING = 87; K_INSTR = 88
K_VARPTR = 90; K_CSRLIN = 91; K_POINT = 92; K_OFF = 93; K_INKEY = 94; K_AND = 110
K_OR = 111; K_XOR = 112; K_EQV = 113; K_IMP = 114; K_MOD = 115; K_HELP = 117; K_SLEEP = 118
K_CAT = 119; K_CLR = 120; K_LTRIM = 121; K_RTRIM = 122; K_TRIM = 123; K_LEFT = 128
K_RIGHT = 129; K_MID = 130; K_RND = 135; K_FRE = 142; K_LEN = 145; K_VAL = 147; K_HEX = 153
K_PEN = 159; K_STICK = 160; K_STRIG = 161; K_FILES = 165; K_FIELD = 166; K_SYSTEM = 167
K_NAME = 168; K_LSET = 169; K_RSET = 170; K_KILL = 171; K_PUT = 172; K_GET = 173
K_RESET = 174; K_COMMON = 175; K_CHAIN = 176; K_DATE = 177; K_TIME = 178; K_PAINT = 179
K_COM = 180; K_CIRCLE = 181; K_DRAW = 182; K_PLAY = 183; K_TIMER = 184; K_ERDEV = 185
K_IOCTL = 186; K_CHDIR = 187; K_MKDIR = 188; K_RMDIR = 189; K_SHELL = 190; K_ENVIRON = 191
K_VIEW = 192; K_WINDOW = 193; K_PMAP = 194; K_PALETTE = 195; K_LCOPY = 196; K_CALLS = 197
K_PCOPY = 201; K_LOCK = 203; K_UNLOCK = 204; K_CVI = 205; K_MKI = 208; K_EXTERR = 215

MSG_BREAK = 'Interrompu'
MSG_AT_LINE = ' à la ligne '

# Caractères 128 à 255 de la page de code 437
CP437 = ('ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐' \
         '└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ ')
        .dup.force_encoding('UTF-8').each_char.map(&:b).freeze

# Erreur BASIC : « code » est le numéro d'erreur.
class GwError < StandardError
  attr_reader :code

  def initialize(code)
    super("erreur BASIC #{code}")
    @code = code
  end
end

# Fin de l'entrée clavier : on quitte l'interpréteur.
class GwExit < StandardError; end

# Ensemble de valeurs adressables (variables simples ou tableau).
class Store
  attr_accessor :d, :type, :dim, :count

  def initialize(type = '!', dim = [], count = 0)
    @d = {}
    @type = type
    @dim = dim
    @count = count
  end
end

# Référence à une variable ou à un élément de tableau.
Ref = Struct.new(:s, :k, :t) do
  def get
    s.d.fetch(k) { t == '$' ? '' : 0 }
  end

  def set(v)
    s.d[k] = v
  end

  def id
    "#{s.object_id}:#{k}"
  end
end

GwFile = Struct.new(:h, :mode, :col, :cnt, :look, :len, :buf, :rec, :eof)
Field = Struct.new(:f, :ofs, :len, :ref)
ForFrame = Struct.new(:ref, :id, :lim, :stp, :lp, :pos)
GosubFrame = Struct.new(:lp, :pos, :for_sp, :while_sp, :jmp, :ev)

class GwBasic
  def initialize
    @prog = [] # Programme : liste triée de [numéro, texte en jetons]
    @curr_line = ''
    @direct_line = ''
    @edit_buf = ''
    @curr_pos = @curr_line_ptr = @stmt_ptr = @stmt_pos = 0
    @force_line = -1
    @err_num = @err_lin = @on_err_line = 0
    @in_handler = false
    @res_ptr = @res_pos = 0
    @jumped = @stop_exec = @terminated = @tron = false
    @key_function = @break_flag = false
    @cont_ok = @cont_jump = false
    @cont_ptr = @cont_pos = 0
    # Accumulateur : type (%, !, #, $), valeur numérique et chaîne
    @vt = '!'
    @vn = 0
    @vs = ''
    @vars = Store.new
    @arrays = {}
    @fns = {}
    @def_t = {}
    @opt_base = @fn_depth = @ev_depth = 0
    @for_stk = []
    @gosub_stk = []
    @while_stk = []
    @data_ptr = 1
    @data_pos = @data_line = 0
    @data_in = false
    @rnd_x = 0
    @out_f = @lp_col = 0
    @files = {}
    @fields = []
    @key_buf = ''.b
    @file_name = ''
    # Touches de fonction F1 à F10
    @key_list = ['', 'LIST ', "RUN\r", 'LOAD"', 'SAVE"', "CONT\r", ',"LPT1', "TRON\r", "TROFF\r",
                 'KEY ', 'SCREEN']
    @auto_line = @auto_step = 10
    @is_auto = @is_edit = false
    @show_ok = true
    @def_seg = 0
    @mem = {}
    @poll_cnt = 0
    @p_oct = 4
    @p_len = 4
    @p_tempo = 120
    @p_style = 7
    @ev_line = Array.new(30, 0)
    @ev_st = Array.new(30, 0)
    @ev_pend = Array.new(30, false)
    @timer_int = 1
    @timer_ref = 0
    @common_str = ','.dup
    @env = {}
    @usr_def = 0
    @var_ptrs = {}
    @ptr_keys = {}
    # Écran texte
    @scr_w = 80
    @v_top = 1
    @v_bot = 24
    @row = 1
    @col = 0
    @tty_in = STDIN.tty?
    @tty_out = STDOUT.tty?
    @raw = false
    @stty_saved = nil
    @eof_count = 0
    # Écran graphique
    @in_graph = false
    @g_mode = 0
    @gw = 640
    @gh = 200
    @glx = @gly = 0
    @g_col = @g_row = 0
    @g_fore = 15
    @g_back = 0
    @pix = {}
    @g_text = {}
    @palette = []
    @g_dirty = false
    @g_last = 0.0
    @view_on = @win_on = @win_scr = false
    @vx1 = @vy1 = @vx2 = @vy2 = @vox = @voy = 0
    @wx1 = @wy1 = 0
    @wx2 = @wy2 = 1
    @draw_scale = 4
    clear_all
  end

  def restore_terminal
    raw_mode(false)
    STDOUT.write("\e[0m") if @tty_out
  end

  def interrupt
    @break_flag = true
  end

  def run(file)
    # Comme sous DOS : 24 lignes de travail et les touches de fonction sur la 25e
    if @tty_out
      STDOUT.write("\e[2J\e[1;24r")
      @key_function = true
      show_function_key
      STDOUT.write("\e[1;1H")
    end
    write_text("GW-BASIC Clone #{VERSION_GWBASIC}")
    new_line
    write_text('Licence libre et open source MIT 2021, 2022, 2024, 2026')
    new_line
    begin
      unless file.empty?
        @file_name = file
        process_line("RUN \"#{file}\"")
      end
      until @terminated
        if @show_ok
          raw_mode(false)
          render_graph
          new_line if !graph_text? && @col > 0
          @out_f = 0
          out_s('Ok')
          out_ln
        end
        @show_ok = true
        prefix = ''
        if @is_edit
          # Sans éditeur plein écran : la ligne est affichée, puis retapée
          write_text(@edit_buf)
          new_line
          @is_edit = false
        elsif @is_auto
          prefix = "#{@auto_line}#{find_line(@auto_line)[0] ? '*' : ' '}"
          write_text(prefix)
        end
        line = edit_line
        if line.nil?
          new_line
          @is_auto = false
          @show_ok = false
          next
        end
        if @is_auto && !prefix.empty?
          # Une ligne vide termine la numérotation automatique
          if line.empty?
            @is_auto = false
            next
          end
          line = prefix + line
        end
        process_line(line)
      end
    rescue GwExit
      # Fin de l'entrée
    end
    close_all
    render_graph
    STDOUT.write("\e[0m\e[r\e[2J\e[H") if @tty_out
    restore_terminal
  end

  private

  # ----- Utilitaires ---------------------------------------------------------

  def err(n)
    raise GwError.new(n)
  end

  def syn_err
    err(2)
  end

  def rep(c, n)
    c * n.to_i.clamp(0, 255)
  end

  def lt(s)
    s.sub(/\A[ \t]+/, '')
  end

  def rt(s)
    s.sub(/(?<![ \t])[ \t]+\z/, '')
  end

  # Sous-chaîne qui n'est jamais nil (positions à partir de 0)
  def sub_str(s, start, len = s.bytesize)
    return ''.dup if len <= 0

    s[start, len] || ''.dup
  end

  def round_i(x)
    x >= 0 ? (x + 0.5).to_i : -(0.5 - x).to_i
  end

  # Division entière tronquée vers zéro, comme le « Div » du Pascal
  def tdiv(a, b)
    q = a.abs / b.abs
    (a < 0) == (b < 0) ? q : -q
  end

  def sng(x)
    [x].pack('f').unpack1('f')
  end

  def cint(x)
    err(6) if x <= -32768.5 || x >= 32767.5
    round_i(x)
  end

  def word(x)
    round_i(x) & 0xFFFF
  end

  # ----- Analyse du texte de la ligne courante --------------------------------

  def cur
    @curr_line[@curr_pos] || "\0"
  end

  def skip_sp
    @curr_pos += 1 while (c = @curr_line[@curr_pos]) && (c == ' ' || c == "\t")
  end

  def next_ch
    skip_sp
    cur
  end

  def tok_at(p)
    c = @curr_line.getbyte(p)
    return 0 unless c
    return @curr_line.getbyte(p + 1) || 0 if c == 0xFF

    c >= 0x81 ? c - 0x80 : 0
  end

  def peek_tok
    skip_sp
    tok_at(@curr_pos)
  end

  def skip_tok
    @curr_pos += cur.getbyte(0) == 0xFF ? 2 : 1
  end

  def accept_tok(t)
    return false unless peek_tok == t

    skip_tok
    true
  end

  def expect_tok(t)
    syn_err unless accept_tok(t)
  end

  def accept(c)
    return false unless next_ch == c

    @curr_pos += 1
    true
  end

  def expect(c)
    syn_err unless accept(c)
  end

  def digit?(c)
    !c.nil? && c >= '0' && c <= '9'
  end

  def alpha?(c)
    !c.nil? && c >= 'A' && c <= 'Z'
  end

  def name_char?(c)
    alpha?(c) || digit?(c) || c == '.'
  end

  def type_char?(c)
    c == '%' || c == '!' || c == '#' || c == '$'
  end

  def at_digit?
    digit?(next_ch)
  end

  def end_of_stmt?
    c = next_ch
    c == "\0" || c == ':' || c == "'" || tok_at(@curr_pos) == K_ELSE
  end

  def tok_str(k)
    k <= 126 ? (0x80 + k).chr : "\xFF".b + k.chr
  end

  def skip_string
    loop do
      @curr_pos += 1
      c = @curr_line[@curr_pos]
      break if c.nil? || c == '"'
    end
    @curr_pos += 1
  end

  # Avance jusqu'à la fin d'un DATA (':' hors guillemets).
  def skip_data
    q = false
    while (c = @curr_line[@curr_pos])
      if c == '"'
        q = !q
      elsif c == ':' && !q
        return
      end
      @curr_pos += 1
    end
  end

  # Avance jusqu'à la fin de l'instruction courante.
  def skip_stmt
    while (c = @curr_line[@curr_pos])
      if c == '"'
        skip_string
      elsif c == ':' || c == "'" || tok_at(@curr_pos) == K_ELSE
        return
      else
        @curr_pos += c.getbyte(0) == 0xFF ? 2 : 1
      end
    end
  end

  # Lecture d'un nom de variable, avec son suffixe de type.
  def read_name
    k = ''.dup
    skip_sp
    while name_char?(c = cur)
      k << c if k.bytesize < 40
      @curr_pos += 1
    end
    t = cur
    if type_char?(t)
      @curr_pos += 1
    else
      t = @def_t[k[0]] || '!'
    end
    k + t
  end

  def parse_line_num
    syn_err unless at_digit?
    l = 0
    while digit?(c = cur)
      l = l * 10 + c.to_i if l < 100_000
      @curr_pos += 1
    end
    syn_err if l > 65529
    l
  end

  def read_word
    k = ''.dup
    skip_sp
    while alpha?(c = cur)
      k << c
      @curr_pos += 1
    end
    k
  end

  # ----- Liste des lignes du programme ----------------------------------------

  # Retourne [trouvée, position à partir de 1].
  def find_line(n)
    l = 0
    h = @prog.size - 1
    while l <= h
      m = (l + h) >> 1
      return [true, m + 1] if @prog[m][0] == n

      if @prog[m][0] < n
        l = m + 1
      else
        h = m - 1
      end
    end
    [false, l + 1]
  end

  def store_line(n, text)
    found, i = find_line(n)
    @prog.delete_at(i - 1) if found
    return if text.empty?

    err(7) if @prog.size >= MAX_LINE
    @prog.insert(i - 1, [n, text])
  end

  def load_line(p)
    @curr_line = if p == 0
                   @direct_line
                 else
                   @prog[p - 1] ? @prog[p - 1][1] : ''
                 end
    @curr_line_ptr = p
  end

  # ----- Conversion en jetons (comme le « cruncher » du GW-BASIC) -------------

  def up_at(s, i)
    s[i] ? s[i].upcase : "\0"
  end

  # Retourne [jeton, longueur] du mot réservé à la position i.
  def match_kw(s, i)
    len = s.bytesize
    if i + 4 < len && up_at(s, i) == 'G' && up_at(s, i + 1) == 'O' && s[i + 2] == ' '
      j = i + 2
      j += 1 while j + 1 < len && s[j] == ' '
      c = up_at(s, j + 1)
      return [K_GOTO, j + 2 - i] if up_at(s, j) == 'T' && c == 'O'
      return [K_GOSUB, j + 3 - i] if up_at(s, j) == 'S' && c == 'U' && up_at(s, j + 2) == 'B'
    end
    first = up_at(s, i)
    KW.each_with_index do |w, k|
      n = w.bytesize
      next if n == 0 || i + n > len || w[0] != first || s[i, n].upcase != w

      if w[n - 1] == '(' || k == K_FN || k == K_USR || i + n >= len || !name_char?(up_at(s, i + n))
        return [k, n]
      end
    end
    [0, 0]
  end

  def crunch(s)
    r = ''.b
    i = 0
    len = s.bytesize
    in_q = lit = data_m = false
    while i < len
      c = s[i]
      u = c.upcase
      if lit
        r << c
      elsif c == '"'
        in_q = !in_q
        r << c
      elsif in_q
        r << c
      elsif data_m
        r << c
        data_m = false if c == ':'
      elsif c == "'"
        lit = true
        r << c
      elsif c == '?'
        r << tok_str(K_PRINT)
      elsif alpha?(u)
        k, l = match_kw(s, i)
        if k > 0
          r << tok_str(k)
          i += l
          lit = true if k == K_REM
          data_m = true if k == K_DATA
          next
        end
        while i < len && name_char?(s[i].upcase)
          r << s[i].upcase
          i += 1
        end
        next
      elsif digit?(c) || c == '.'
        while i < len && (digit?(s[i]) || s[i] == '.')
          r << s[i]
          i += 1
        end
        e = up_at(s, i)
        if i + 1 < len && (e == 'E' || e == 'D') && '0123456789+-'.include?(s[i + 1])
          r << e << s[i + 1]
          i += 2
          while i < len && digit?(s[i])
            r << s[i]
            i += 1
          end
        end
        next
      elsif c == '&'
        r << c
        i += 1
        while i < len && '0123456789ABCDEFHO'.include?(s[i].upcase)
          r << s[i].upcase
          i += 1
        end
        next
      elsif c.getbyte(0) < 0x80
        r << c
      end
      i += 1
    end
    sub_str(r, 0, 255)
  end

  # Conversion inverse, pour LIST et SAVE.
  def detok(s)
    r = ''.b
    len = s.bytesize
    in_q = lit = data_m = false
    i = 0
    while i < len
      c = s[i]
      if lit
        r << c
      elsif c == '"'
        in_q = !in_q
        r << c
      elsif in_q
        r << c
      elsif data_m
        r << c
        data_m = false if c == ':'
      elsif c == "'"
        lit = true
        r << c
      elsif c.getbyte(0) >= 0x81
        if c.getbyte(0) == 0xFF
          i += 1
          t = s.getbyte(i) || 0
        else
          t = c.getbyte(0) - 0x80
        end
        r << KW[t] if KW[t]
        lit = true if t == K_REM
        data_m = true if t == K_DATA
      else
        r << c
      end
      i += 1
    end
    r
  end

  # ----- Écran ----------------------------------------------------------------

  def utf8?(s)
    s.dup.force_encoding('UTF-8').valid_encoding?
  end

  # Convertit les octets de la page de code 437 (programmes DOS) en UTF-8.
  def to_utf8(s)
    return s if utf8?(s)

    s.b.gsub(/[\x80-\xFF]/n) { |c| CP437[c.getbyte(0) - 128] }
  end

  def ansi(code)
    STDOUT.write("\e[#{code}") if @tty_out
  end

  # Écrit du texte sur l'écran en suivant la position du curseur.
  def write_text(s)
    return if s.empty?

    STDOUT.write(to_utf8(s))
    n = if utf8?(s)
          s.dup.force_encoding('UTF-8').each_char.count { |c| c.ord >= 32 }
        else
          s.bytesize
        end
    @col += n
    while @col > @scr_w
      @col -= @scr_w
      @row = [@row + 1, @v_bot].min
    end
  end

  def new_line
    STDOUT.write("\n")
    @col = 0
    @row = [@row + 1, @v_bot].min
  end

  def gr_new_line
    @g_col = 0
    @g_row += 1 if @g_row < 23
  end

  def gr_out(s)
    s.each_char do |c|
      if c == "\r"
        gr_new_line
      elsif c >= ' '
        gr_new_line if @g_col >= @scr_w
        (@g_text[@g_row] ||= {})[@g_col] = [c, @g_fore]
        @g_col += 1
      end
    end
    @g_dirty = true
  end

  # En mode graphique sur un terminal, le texte fait partie de l'image.
  def graph_text?
    @in_graph && @tty_out
  end

  def print_to_lpt(s)
    File.open('LPT1.TXT', 'ab') { |f| f.write(s) }
  rescue SystemCallError, IOError
    err(57)
  end

  def file_write(f, s)
    f.h.write(s)
  rescue SystemCallError, IOError
    err(57)
  end

  def out_s(s)
    if @out_f == 0
      graph_text? ? gr_out(s) : write_text(s)
    elsif @out_f == -1
      print_to_lpt(s)
      @lp_col += s.bytesize
    else
      f = @files[@out_f]
      file_write(f, s)
      f.col += s.bytesize
      f.cnt += s.bytesize
    end
  end

  def out_ln
    if @out_f == 0
      graph_text? ? gr_new_line : new_line
    elsif @out_f == -1
      print_to_lpt("\n")
      @lp_col = 0
    else
      file_write(@files[@out_f], "\n")
      @files[@out_f].col = 0
    end
  end

  def out_col
    return graph_text? ? @g_col : @col if @out_f == 0
    return @lp_col if @out_f == -1

    @files[@out_f].col
  end

  def out_width
    return @scr_w if @out_f == 0

    @out_f == -1 ? 80 : 255
  end

  def err_text(n)
    s = ERRMSG[n]
    s && !s.empty? ? s : 'Erreur non imprimable'
  end

  def screen_msg(s)
    @out_f = 0
    out_ln if out_col > 0
    out_s(s)
    out_ln
  end

  # Division par zéro et dépassement : un message, puis l'exécution continue.
  def soft_err(n)
    err(n) if @on_err_line != 0 && !@in_handler
    f = @out_f
    screen_msg(err_text(n))
    @out_f = f
  end

  def show_function_key
    return if @in_graph || !@tty_out

    STDOUT.write("\e7\e[25;1H\e[2K")
    if @key_function
      n = @scr_w / 8
      (1..n).each do |i|
        temp = sub_str(@key_list[i].delete("\r"), 0, 6)
        STDOUT.write("\e[0m#{i % 10}\e[7m".b + temp + "\e[0m")
        STDOUT.write(rep(' ', 7 - temp.bytesize)) if i < n
      end
    end
    STDOUT.write("\e8")
  end

  def clear_screen
    ansi('2J')
    ansi("#{@v_top};1H")
    STDOUT.write("\n") if !@tty_out && @col > 0
    @row = @v_top
    @col = 0
  end

  # ----- Image du mode graphique ----------------------------------------------

  def view_rect
    return [@vx1, @vy1, @vx2, @vy2] if @view_on

    [0, 0, @gw - 1, @gh - 1]
  end

  # Les coordonnées des fonctions suivantes sont relatives à la fenêtre VIEW
  def put_pixel(x, y, c)
    x1, y1, x2, y2 = view_rect
    x += x1
    y += y1
    return if x < x1 || y < y1 || x > x2 || y > y2

    @pix[y * @gw + x] = c
    @g_dirty = true
  end

  def get_pixel(x, y)
    x1, y1 = view_rect
    x += x1
    y += y1
    return 0 if x < 0 || y < 0 || x >= @gw || y >= @gh

    @pix[y * @gw + x] || 0
  end

  def bar(x1, y1, x2, y2, c)
    x1 = [x1, -@gw].max
    y1 = [y1, -@gh].max
    x2 = [x2, 2 * @gw].min
    y2 = [y2, 2 * @gh].min
    y1.upto(y2) { |y| x1.upto(x2) { |x| put_pixel(x, y, c) } }
  end

  def draw_line(x1, y1, x2, y2, c)
    dx = (x2 - x1).abs
    dy = -(y2 - y1).abs
    sx = x1 < x2 ? 1 : -1
    sy = y1 < y2 ? 1 : -1
    e = dx + dy
    200_000.times do
      put_pixel(x1, y1, c)
      break if x1 == x2 && y1 == y2

      e2 = 2 * e
      if e2 >= dy
        e += dy
        x1 += sx
      end
      if e2 <= dx
        e += dx
        y1 += sy
      end
    end
  end

  def rectangle(x1, y1, x2, y2, c)
    draw_line(x1, y1, x2, y1, c)
    draw_line(x2, y1, x2, y2, c)
    draw_line(x2, y2, x1, y2, c)
    draw_line(x1, y2, x1, y1, c)
  end

  def ellipse(x, y, a1, a2, rx, ry, c)
    a2 += 360 if a2 < a1
    steps = ((rx + ry) * (a2 - a1) / 45).clamp(8, 4000)
    px = py = nil
    (0..steps).each do |i|
      t = (a1 + (a2 - a1).to_f * i / steps) * Math::PI / 180
      nx = round_i(x + rx * Math.cos(t))
      ny = round_i(y - ry * Math.sin(t))
      if px.nil?
        put_pixel(nx, ny, c)
      else
        draw_line(px, py, nx, ny, c)
      end
      px = nx
      py = ny
    end
  end

  # Couleur RVB d'une des 64 couleurs EGA.
  def ega_color(v)
    r = ((v >> 2) & 1) * 170 + ((v >> 5) & 1) * 85
    g = ((v >> 1) & 1) * 170 + ((v >> 4) & 1) * 85
    b = (v & 1) * 170 + ((v >> 3) & 1) * 85
    "#{r};#{g};#{b}"
  end

  def reset_palette
    @palette = [0, 1, 2, 3, 4, 5, 20, 7, 56, 57, 58, 59, 60, 61, 62, 63]
  end

  # Affiche l'écran graphique dans le terminal : 80 colonnes sur 25 lignes,
  # deux points par caractère (demi-blocs, couleurs 24 bits).
  def render_graph
    return if !@in_graph || !@tty_out || !@g_dirty

    @g_dirty = false
    @g_last = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    bw = @gw / 80
    bh = @gh / 50.0
    sub = {}
    @pix.each do |p, c|
      next if c == 0

      key = (p / @gw / bh).to_i * 80 + (p % @gw) / bw
      counts = (sub[key] ||= Hash.new(0))
      counts[c] += 1
    end
    # La couleur la plus fréquente du bloc, pour conserver les traits fins
    color = lambda do |x, y|
      counts = sub[y * 80 + x]
      ega_color(@palette[counts ? counts.max_by { |_, n| n }[0] : @g_back & 15])
    end
    out = ''.b
    text_w = [1, 80 / @scr_w].max
    # Chaque rangée est positionnée : aucun saut de ligne, donc aucun défilement
    25.times do |row|
      out << "\e[#{row + 1};1H"
      80.times do |x|
        cell = x / text_w
        if (t = @g_text.dig(row, cell))
          if x % text_w == 0
            out << "\e[48;2;#{ega_color(@palette[@g_back & 15])};38;2;#{ega_color(@palette[t[1] & 15])}m"
            out << to_utf8(t[0]).b << ' ' * (text_w - 1)
          end
          next
        end
        out << "\e[38;2;#{color.call(x, 2 * row)};48;2;#{color.call(x, 2 * row + 1)}m" << '▀'
      end
      out << "\e[0m"
    end
    # Le curseur est placé là où le texte suivant sera écrit
    STDOUT.write(out + "\e[#{@g_row + 1};#{@g_col * text_w + 1}H")
  end

  # ----- Clavier ----------------------------------------------------------------

  # Lecture touche par touche : disponible seulement avec « stty » (Unix).
  def raw_mode(on)
    return if !@tty_in || Gem.win_platform? || on == @raw

    @stty_saved ||= `stty -g 2>/dev/null`.strip
    return if @stty_saved.empty?

    if on
      system('stty -icanon -echo min 1 2>/dev/null')
    else
      system('stty', @stty_saved, err: File::NULL)
    end
    @raw = on
  rescue SystemCallError
    @stty_saved = ''
  end

  def input_ready?(seconds)
    !IO.select([STDIN], nil, nil, seconds).nil?
  end

  # Convertit les séquences d'un terminal en touches étendues du PC.
  KEY_MAP = {
    "\e[A" => "\0H", "\e[B" => "\0P", "\e[C" => "\0M", "\e[D" => "\0K",
    "\e[H" => "\0G", "\e[F" => "\0O", "\e[2~" => "\0R", "\e[3~" => "\0S",
    "\eOP" => "\0;", "\eOQ" => "\0<", "\eOR" => "\0=", "\eOS" => "\0>",
    "\e[15~" => "\0?", "\e[17~" => "\0@", "\e[18~" => "\0A", "\e[19~" => "\0B",
    "\e[20~" => "\0C", "\e[21~" => "\0D", "\n" => "\r", "\x7F" => "\x08"
  }.freeze
  KEY_PATTERN = Regexp.union(KEY_MAP.keys)

  def poll_key
    return unless @raw && input_ready?(0)

    s = STDIN.readpartial(64).b.gsub(KEY_PATTERN, KEY_MAP)
    n = s.bytesize
    arrows = { 72 => 11, 75 => 12, 77 => 13, 80 => 14 }
    i = 0
    while i < n
      c = s[i]
      e = ''
      k = 0
      if c == "\0" && i + 1 < n
        i += 1
        e = s[i]
        o = e.getbyte(0)
        k = o >= 59 && o <= 68 ? o - 58 : arrows.fetch(o, 0)
      end
      if k > 0 && @ev_st[k] != 0
        @ev_pend[k] = true
      elsif c == "\x03"
        @break_flag = true
      elsif @key_buf.bytesize < 18
        @key_buf << c << e
      end
      i += 1
    end
  rescue EOFError
    raise GwExit
  end

  # Un caractère de l'entrée redirigée ; nil à la fin.
  def read_char
    c = STDIN.read(1)
    c == "\n" ? "\r" : c
  end

  def inkey
    if @tty_in
      raw_mode(true)
      poll_key
      render_graph if @in_graph && Process.clock_gettime(Process::CLOCK_MONOTONIC) - @g_last > 0.1
      sleep(0.001) if @key_buf.empty?
    elsif @key_buf.empty?
      c = read_char
      if c.nil?
        # Évite une boucle sans fin quand l'entrée redirigée est épuisée
        @eof_count += 1
        raise GwExit if @eof_count > 10_000
      else
        @key_buf = c.dup
      end
    end
    return '' if @key_buf.empty?

    n = @key_buf.getbyte(0) == 0 ? 2 : 1
    k = sub_str(@key_buf, 0, n)
    @key_buf = sub_str(@key_buf, n)
    k
  end

  def get_key
    render_graph
    while @key_buf.empty?
      raw_mode(true) if @tty_in
      if @raw
        poll_key if input_ready?(0.1)
      else
        c = read_char
        raise GwExit if c.nil?

        @key_buf = c.dup
      end
      return "\x03" if @break_flag
    end
    c = @key_buf[0]
    @key_buf = sub_str(@key_buf, 1)
    c
  end

  # Lit une ligne au clavier. Retourne nil après Ctrl+C.
  def edit_line
    render_graph
    raw_mode(false)
    @key_buf = ''.b
    STDOUT.flush
    if @tty_in && !Gem.win_platform?
      nil while !@break_flag && !input_ready?(0.2)
    end
    if @break_flag
      @break_flag = false
      return nil
    end
    s = STDIN.gets
    raise GwExit if s.nil?

    s = s.b.sub(/[\r\n]+\z/, '')
    STDOUT.write("#{s}\n") unless @tty_in
    unless graph_text?
      @col = 0
      @row = [@row + 1, @v_bot].min
    end
    sub_str(s, 0, 254)
  end

  # ----- Valeurs numériques ----------------------------------------------------

  def max_t(a, b)
    return '#' if a == '#' || b == '#'

    a == '!' || b == '!' ? '!' : '%'
  end

  def fix_val(x, t)
    if x.abs > MAX_NUM
      soft_err(6)
      x = x < 0 ? -MAX_NUM : MAX_NUM
    end
    t = '!' if t == '%' && (x < -32768 || x > 32767)
    @vn = case t
          when '%' then x.to_i
          when '!' then sng(x)
          else x.to_f
          end
    @vt = t
  end

  def fix_i(i)
    fix_val(i, '%')
  end

  def need_num
    err(13) if @vt == '$'
  end

  def set_str(s)
    @vs = s
    @vt = '$'
  end

  def to_int
    need_num
    cint(@vn)
  end

  def to_byte
    i = to_int
    err(5) if i < 0 || i > 255
    i
  end

  def num_base(l, b)
    l.to_s(b).upcase
  end

  # Conversion d'un nombre en texte selon les règles du GW-BASIC : 7 chiffres
  # en simple précision, 16 en double précision.
  def num_to_str(x, t)
    neg = x < 0
    x = -x if neg
    if t == '%'
      s = round_i(x).to_s
    elsif x == 0
      s = '0'
    else
      p = t == '#' ? 16 : 7
      # 18 chiffres significatifs : x = 0,D x 10^(e+1)
      mantisse, e = format('%.17e', x).split('e')
      d = mantisse.delete('.')
      e = e.to_i
      if d.size > p
        up = d[p] >= '5'
        d = d[0, p]
        if up
          i = p - 1
          while i >= 0 && d[i] == '9'
            d[i] = '0'
            i -= 1
          end
          if i < 0
            d = "1#{d}"[0, p]
            e += 1
          else
            d[i] = (d[i].to_i + 1).to_s
          end
        end
      end
      d = d.sub(/0+\z/, '')
      d = '0' if d.empty?
      n = d.size
      k = e + 1
      if k > p || (k <= 0 && n - k > p)
        s = d[0].dup
        s << '.' << d[1..] if n > 1
        s << (t == '#' ? 'D' : 'E') << (k < 1 ? '-' : '+') << format('%02d', (k - 1).abs)
      elsif k <= 0
        s = ".#{'0' * -k}#{d}"
      elsif n <= k
        s = d + '0' * (k - n)
      else
        s = "#{d[0, k]}.#{d[k..]}"
      end
    end
    ((neg ? '-' : ' ') + s).b
  end

  # Lecture d'un nombre (constante, VAL, INPUT, READ) à partir de la position
  # p. Retourne [lu, valeur, type, nouvelle position]. En mode « lenient », les
  # espaces sont ignorés et le signe est permis.
  def scan_num(s, p, lenient)
    ch = lambda do
      p += 1 while lenient && (s[p] == ' ' || s[p] == "\t")
      s[p] ? s[p].upcase : "\0"
    end
    x = 0
    t = '!'
    neg = any = false
    p0 = p
    c = ch.call
    if lenient && (c == '+' || c == '-')
      neg = c == '-'
      p += 1
      c = ch.call
    end
    if c == '&'
      p += 1
      c = ch.call
      b = 8
      if c == 'H'
        b = 16
        p += 1
      elsif c == 'O'
        p += 1
      end
      l = 0
      loop do
        i = '0123456789ABCDEF'.index(ch.call)
        break if i.nil? || i >= b

        l = l * b + i
        p += 1
        any = true
        err(6) if l > 65535
      end
      l -= 65536 if l > 32767
      x = l
      t = '%'
    else
      m = ''.dup
      dot = exp_s = false
      dig = frac = exp_v = 0
      loop do
        c = ch.call
        if digit?(c)
          any = true
          if m.empty? && c == '0'
            frac += 1 if dot
          elsif m.size < 20
            m << c
            frac += 1 if dot
          elsif !dot
            frac -= 1
          end
          dig += 1 unless m.empty?
        elsif c == '.' && !dot
          dot = true
        else
          break
        end
        p += 1
      end
      if any && (c == 'E' || c == 'D')
        i = p
        p += 1
        exp_neg = false
        c = ch.call
        if c == '+' || c == '-'
          exp_neg = c == '-'
          p += 1
        end
        if digit?(ch.call)
          exp_s = true
          t = '#' if s[i].upcase == 'D'
          while digit?(d = ch.call)
            exp_v = exp_v * 10 + d.to_i if exp_v < 1000
            p += 1
          end
          exp_v = -exp_v if exp_neg
        else
          p = i
        end
      end
      c = ch.call
      if !lenient && (c == '%' || c == '!' || c == '#')
        t = c
        p += 1
      elsif !exp_s
        if dig > 7
          t = '#'
        elsif !dot
          t = '%'
        end
      end
      unless m.empty?
        exp_v -= frac
        if m.size + exp_v > 39
          soft_err(6)
          x = MAX_NUM
        elsif m.size + exp_v >= -38
          x = "#{m}E#{exp_v}".to_f
        end
        x = MAX_NUM if x > MAX_NUM
      end
      if t == '%' && x > 32767
        err(6) if c == '%' && !lenient
        t = '!'
      end
    end
    p = p0 unless any
    x = -x if neg
    if t == '%'
      x = cint(x)
    elsif t == '!'
      x = sng(x)
    else
      x = x.to_f
    end
    [any, x, t, p]
  end

  # ----- Variables et tableaux --------------------------------------------------

  ELEMENT_SIZE = { '%' => 2, '!' => 4, '#' => 8, '$' => 4 }.freeze

  def make_arr(name, dims)
    t = name[-1]
    size = ELEMENT_SIZE[t]
    count = 1
    dims.each do |d|
      err(9) if d < @opt_base
      count *= d - @opt_base + 1
      err(7) if count * size > 65520
    end
    @arrays[name] = Store.new(t, dims, count)
  end

  def var_ref(name)
    t = name[-1]
    @vars.d[name] = t == '$' ? '' : 0 unless @vars.d.key?(name)
    Ref.new(@vars, name, t)
  end

  # Analyse d'une référence de variable (scalaire ou élément de tableau).
  def get_var_ref
    syn_err unless alpha?(next_ch)
    k = read_name
    c = cur
    return var_ref(k) if c != '(' && c != '['

    @curr_pos += 1
    sub = []
    begin
      err(9) if sub.size >= MAX_DIM
      evaluate
      sub << to_int
    end while accept(',')
    syn_err unless accept(')') || accept(']')
    a = @arrays[k] || make_arr(k, Array.new(sub.size, 10))
    err(9) if a.dim.size != sub.size
    idx = 0
    sub.each_with_index do |n, i|
      err(9) if n < @opt_base || n > a.dim[i]
      idx = idx * (a.dim[i] - @opt_base + 1) + n - @opt_base
    end
    Ref.new(a, idx, k[-1])
  end

  def load_ref(r)
    @vt = r.t
    if r.t == '$'
      @vs = r.get
    else
      @vn = r.get
    end
  end

  def store_num(r, x)
    case r.t
    when '%' then r.set(cint(x))
    when '!' then r.set(sng(x))
    else r.set(x.to_f)
    end
  end

  # Range l'accumulateur dans la variable.
  def store_val(r)
    err(13) if (r.t == '$') != (@vt == '$')
    if r.t == '$'
      r.set(@vs)
    else
      store_num(r, @vn)
    end
  end

  # Accès aux octets d'un tableau numérique (GET, PUT et PALETTE USING)
  PACK_FORMAT = { '%' => ['v', 2], '!' => ['e', 4], '#' => ['E', 8] }.freeze

  def get_byte(a, o)
    f, size = PACK_FORMAT[a.type]
    [a.d[o / size] || 0].pack(f).getbyte(o % size)
  end

  def set_byte(a, o, b)
    f, size = PACK_FORMAT[a.type]
    i = o / size
    s = [a.d[i] || 0].pack(f)
    s.setbyte(o % size, b & 255)
    v = s.unpack1(f)
    v -= 65536 if a.type == '%' && v > 32767
    a.d[i] = v
  end

  def get_int(a, o)
    v = get_byte(a, o) | (get_byte(a, o + 1) << 8)
    v > 32767 ? v - 65536 : v
  end

  # ----- Fichiers ----------------------------------------------------------------

  def f_peek(n)
    f = @files[n]
    f.look ||= f.h.read(1) || "\x1A"
  end

  def f_get(n)
    c = f_peek(n)
    if c != "\x1A"
      @files[n].look = nil
      @files[n].cnt += 1
    end
    c
  end

  def f_eof?(n)
    f_peek(n) == "\x1A"
  end

  def check_file(n, m)
    err(52) if n < 1 || n > MAX_FILE || !@files[n]
    mode = @files[n].mode
    if (m == 'I' && mode != 'I') || (m == 'O' && mode != 'O' && mode != 'A') || (m == 'R' && mode != 'R')
      err(54)
    end
    n
  end

  def file_length(n)
    f = @files[n]
    f.h.flush
    f.h.stat.size
  end

  def close_file(n)
    f = @files[n]
    return unless f

    begin
      f.h.close
    rescue SystemCallError, IOError
      # Le fichier est abandonné
    end
    drop_fields(n, nil) if f.mode == 'R'
    @files.delete(n)
  end

  def close_all
    (1..MAX_FILE).each { |n| close_file(n) }
  end

  def drop_fields(n, id)
    @fields.reject! { |f| (n == 0 || f.f == n) && (id.nil? || f.ref.id == id) }
  end

  # Code d'erreur BASIC selon la cause d'un échec d'accès au système.
  def io_error(path)
    dir = File.dirname(path)
    return 76 unless File.directory?(dir)
    return 75 if File.directory?(path)
    return File.writable?(dir) ? 53 : 70 unless File.exist?(path)

    70
  end

  def dir_names(dir)
    Dir.children(dir).map(&:b).sort
  rescue SystemCallError
    []
  end

  # Sous DOS les noms ne tiennent pas compte de la casse.
  def find_file(name)
    return name if name.empty? || File.exist?(name)

    dir = File.dirname(name)
    base = File.basename(name)
    found = dir_names(dir).find { |n| n.casecmp(base) == 0 }
    found ? "#{dir}/".b + found : name
  end

  def read_file(path)
    File.file?(path) ? File.binread(path) : nil
  rescue SystemCallError
    nil
  end

  def write_file(path, data)
    File.binwrite(path, data)
  rescue SystemCallError
    err(io_error(path))
  end

  # ----- Mémoire simulée et nombres au format Microsoft -----------------------

  def peek_b(a)
    @mem[a & 0xFFFF] || 0
  end

  def poke_b(a, b)
    @mem[a & 0xFFFF] = b & 255
  end

  def mbf_to_num(s, n)
    e = s.getbyte(n)
    return 0 if e == 0

    m = 0.0
    n.times do |i|
      m = (m + (i == n - 1 ? s.getbyte(i) | 0x80 : s.getbyte(i))) / 256
    end
    m *= 2.0**(e - 128)
    s.getbyte(n - 1) & 0x80 != 0 ? -m : m
  end

  def num_to_mbf(x, n)
    s = "\0".b * (n + 1)
    return s if x == 0

    neg = x < 0
    x = x.abs.to_f
    e = 128
    while x >= 1
      x /= 2
      e += 1
    end
    while x < 0.5
      x *= 2
      e -= 1
    end
    if e > 0 && e < 256
      (n - 1).downto(0) do |i|
        x *= 256
        b = x.to_i
        x -= b
        s.setbyte(i, b)
      end
      s.setbyte(n - 1, (s.getbyte(n - 1) & 0x7F) | (neg ? 0x80 : 0))
      s.setbyte(n, e)
    end
    s
  end

  # Générateur aléatoire du GW-BASIC (congruentiel sur 24 bits).
  def do_rnd(x)
    if x < 0
      l = [x].pack('e').unpack1('V')
      @rnd_x = (l & 0xFFFF) | ((((l >> 16) & 0x7F) | ((l >> 24) & 0x80)) << 16)
    end
    @rnd_x = (@rnd_x * 214_013 + 2_531_011) % 16_777_216 if x != 0
    @rnd_x / 16_777_216.0
  end

  # ----- Coordonnées graphiques -------------------------------------------------

  def scr_x(x)
    x - @vox
  end

  def scr_y(y)
    y - @voy
  end

  def g_color(c)
    return [0, 3, 5, 15][c & 3] if @g_mode == 1
    return c != 0 ? 15 : 0 if @g_mode == 2

    c & 15
  end

  def log_color(p)
    i = 0
    i += 1 while i < 15 && g_color(i) != p
    i
  end

  def v_wid
    @view_on ? @vx2 - @vx1 + 1 : @gw
  end

  def v_hgt
    @view_on ? @vy2 - @vy1 + 1 : @gh
  end

  def clip(x)
    round_i(x.clamp(-32_000, 32_000))
  end

  def map_x(x)
    x = (x - @wx1) * (v_wid - 1).to_f / (@wx2 - @wx1) + @vox if @win_on
    clip(x)
  end

  def map_y(y)
    if @win_on
      d = @win_scr ? y - @wy1 : @wy2 - y
      y = d * (v_hgt - 1).to_f / (@wy2 - @wy1) + @voy
    end
    clip(y)
  end

  def un_x(l)
    return l unless @win_on

    (l - @vox) * (@wx2 - @wx1).to_f / [1, v_wid - 1].max + @wx1
  end

  def un_y(l)
    return l unless @win_on

    v = (l - @voy) * (@wy2 - @wy1).to_f / [1, v_hgt - 1].max
    @win_scr ? v + @wy1 : @wy2 - v
  end

  # Secondes écoulées depuis minuit, au centième
  def secs
    t = Time.now
    t.hour * 3600 + t.min * 60 + t.sec + (t.usec / 10_000) / 100.0
  end

  # VARPTR : clé de 16 bits identifiant l'adresse d'une variable.
  def ptr_key(id)
    @ptr_keys[id] ||= (0x1000 + 8 * @ptr_keys.size) & 0xFFFF
  end

  # Variable désignée dans une chaîne DRAW ou PLAY par VARPTR$ ou par nom.
  # Retourne [référence ou nil, nouvelle position].
  def sub_ref(s, i)
    r = nil
    if i + 2 < s.bytesize && "\x02\x03\x04\x08".include?(s[i])
      r = @var_ptrs[s[i, 3]]
      i += 3
    else
      k = ''.dup
      while s[i] && (name_char?(s[i].upcase) || type_char?(s[i]))
        k << s[i].upcase
        i += 1
      end
      if !k.empty? && alpha?(k[0])
        k << (@def_t[k[0]] || '!') unless type_char?(k[-1])
        r = var_ref(k) if @vars.d.key?(k)
      end
    end
    i += 1 if s[i] == ';'
    [r, i]
  end

  def sub_num(s, i)
    r, i = sub_ref(s, i)
    [r && r.t != '$' ? cint(r.get) : 0, i]
  end

  def env_get(n)
    n = n.upcase
    return @env[n] if @env.key?(n)

    sub_str(ENV[n].to_s.b, 0, 255)
  end

  # ----- Évaluation des expressions ---------------------------------------------

  def evaluate
    @ev_depth += 1
    err(7) if @ev_depth > 30
    eval_log(0)
    @ev_depth -= 1
  end

  def eval_s
    evaluate
    err(13) if @vt != '$'
    @vs
  end

  def eval_n
    evaluate
    need_num
    @vn
  end

  def eval_i
    evaluate
    to_int
  end

  def eval_b
    evaluate
    to_byte
  end

  LOG_OPS = [K_IMP, K_EQV, K_XOR, K_OR, K_AND].freeze

  # AND, OR, XOR, EQV et IMP (NOT est traité comme opérande).
  def eval_log(lev)
    lev == 4 ? eval_rel : eval_log(lev + 1)
    while accept_tok(LOG_OPS[lev])
      a = to_int
      lev == 4 ? eval_rel : eval_log(lev + 1)
      b = to_int
      fix_i(case lev
            when 0 then ~a | b
            when 1 then ~(a ^ b)
            when 2 then a ^ b
            when 3 then a | b
            else a & b
            end)
    end
  end

  # Opérateurs relationnels : = <> >< < > <= =< >= =>
  def eval_rel
    eval_add
    loop do
      op = 0
      loop do
        case next_ch
        when '<' then op |= 1
        when '=' then op |= 2
        when '>' then op |= 4
        else break
        end
        @curr_pos += 1
      end
      return if op == 0

      if @vt == '$'
        l = @vs
        eval_add
        err(13) if @vt != '$'
        d = l <=> @vs
      else
        l = @vn
        eval_add
        need_num
        d = l <=> @vn
      end
      cmp = if d < 0
              1
            else
              d == 0 ? 2 : 4
            end
      fix_i(op & cmp != 0 ? -1 : 0)
    end
  end

  def eval_add
    eval_mod
    loop do
      c = next_ch
      return if c != '+' && c != '-'

      @curr_pos += 1
      if @vt == '$'
        err(13) if c == '-'
        l = @vs
        eval_mod
        err(13) if @vt != '$'
        err(15) if l.bytesize + @vs.bytesize > 255
        @vs = l + @vs
      else
        l = @vn
        ltype = @vt
        eval_mod
        need_num
        fix_val(c == '+' ? l + @vn : l - @vn, max_t(ltype, @vt))
      end
    end
  end

  def eval_mod
    eval_int_div
    while accept_tok(K_MOD)
      a = to_int
      eval_int_div
      int_result(a, to_int, true)
    end
  end

  def eval_int_div
    eval_mul
    while next_ch == '\\'
      @curr_pos += 1
      a = to_int
      eval_mul
      int_result(a, to_int, false)
    end
  end

  def int_result(a, b, is_mod)
    if b == 0
      soft_err(11)
      fix_i(a < 0 ? -32768 : 32767)
    else
      fix_i(is_mod ? a.remainder(b) : tdiv(a, b))
    end
  end

  def eval_mul
    eval_neg
    loop do
      c = next_ch
      return if c != '*' && c != '/'

      @curr_pos += 1
      need_num
      l = @vn
      ltype = @vt
      eval_neg
      need_num
      if c == '*'
        fix_val(l * @vn, max_t(ltype, @vt))
      else
        ltype = max_t(ltype, @vt) == '#' ? '#' : '!'
        if @vn == 0
          soft_err(11)
          fix_val(l < 0 ? -MAX_NUM : MAX_NUM, ltype)
        else
          fix_val(l.to_f / @vn, ltype)
        end
      end
    end
  end

  def eval_neg
    c = next_ch
    if c == '-'
      @curr_pos += 1
      eval_neg
      need_num
      fix_val(-@vn, @vt)
    elsif c == '+'
      @curr_pos += 1
      eval_neg
    else
      eval_pow
    end
  end

  def do_pow(x, y)
    return 1 if y == 0

    if x == 0
      return 0 if y > 0

      soft_err(11)
      return MAX_NUM
    end
    neg = false
    if x < 0
      err(5) if y.floor != y
      x = -x
      neg = y.abs % 2 != 0
    end
    t = y * Math.log(x)
    if t > 88.03
      soft_err(6)
      r = MAX_NUM
    elsif t < -104
      r = 0
    elsif y.floor == y && y.abs <= 64
      n = y.abs.to_i
      r = 1.0
      b = x.to_f
      while n > 0
        r *= b if n.odd?
        b *= b
        n >>= 1
      end
      r = 1 / r if y < 0
    else
      r = Math.exp(t)
    end
    neg ? -r : r
  end

  def eval_pow
    eval_primary
    while next_ch == '^'
      @curr_pos += 1
      need_num
      l = @vn
      ltype = @vt
      c = next_ch
      c == '-' || c == '+' ? eval_neg : eval_primary
      need_num
      t = max_t(ltype, @vt) == '#' ? '#' : '!'
      fix_val(do_pow(l, @vn), t)
    end
  end

  def eval_primary
    c = next_ch
    if digit?(c) || c == '.' || c == '&'
      ok, x, t, @curr_pos = scan_num(@curr_line, @curr_pos, false)
      syn_err unless ok
      @vn = x
      @vt = t
    elsif c == '"'
      set_str(quoted)
    elsif c == '('
      @curr_pos += 1
      evaluate
      expect(')')
    elsif alpha?(c)
      load_ref(get_var_ref)
    elsif c.getbyte(0) >= 0x81
      t = tok_at(@curr_pos)
      skip_tok
      eval_func(t)
    elsif c == "\0" || c == ':'
      err(22)
    else
      syn_err
    end
  end

  # Lit une constante chaîne à partir du guillemet courant.
  def quoted
    @curr_pos += 1
    p = @curr_pos
    @curr_pos += 1 while (c = @curr_line[@curr_pos]) && c != '"'
    s = sub_str(@curr_line, p, @curr_pos - p)
    @curr_pos += 1 if @curr_line[@curr_pos]
    s
  end

  # Appel d'une fonction définie par DEF FN.
  def call_fn
    syn_err unless alpha?(next_ch)
    k = read_name
    err(18) unless @fns[k]
    err(7) if @fn_depth >= 8
    args = []
    if accept('(')
      begin
        syn_err if args.size >= MAX_PARM
        evaluate
        args << [@vt, @vt == '$' ? @vs : @vn]
      end while accept(',')
      expect(')')
    end
    save = [@curr_line, @curr_line_ptr, @curr_pos]
    old = []
    @fn_depth += 1
    begin
      load_line(@fns[k][0])
      @curr_pos = @fns[k][1]
      n = 0
      if accept('(')
        begin
          syn_err if n >= args.size
          r = get_var_ref
          err(13) if (r.t == '$') != (args[n][0] == '$')
          old << [r, r.get]
          r.t == '$' ? r.set(args[n][1]) : store_num(r, args[n][1])
          n += 1
        end while accept(',')
        expect(')')
      end
      syn_err if n != args.size
      expect('=')
      evaluate
    ensure
      old.reverse_each { |ref, v| ref.set(v) }
      @curr_line, @curr_line_ptr, @curr_pos = save
      @fn_depth -= 1
    end
    t = k[-1]
    err(13) if (@vt == '$') != (t == '$')
    return if @vt == '$'

    t == '%' ? fix_i(cint(@vn)) : fix_val(@vn, t)
  end

  def dollar
    syn_err if cur != '$'
    @curr_pos += 1
  end

  # Fonctions prédéfinies.
  def eval_func(t)
    case t
    when K_FN then call_fn
    when K_NOT
      eval_rel
      fix_i(~to_int)
    when K_ERL then fix_val(@err_lin, '!')
    when K_ERR then fix_i(@err_num)
    when K_CSRLIN then fix_i(graph_text? ? @g_row + 1 : @row)
    when K_INKEY then set_str(inkey)
    when K_TIMER then fix_val(secs, '!')
    when K_PMAP
      expect('(')
      x = eval_n
      expect(',')
      n = eval_i
      expect(')')
      case n
      when 0 then fix_i(map_x(x))
      when 1 then fix_i(map_y(x))
      when 2 then fix_val(un_x(clip(x)), '!')
      when 3 then fix_val(un_y(clip(x)), '!')
      else err(5)
      end
    when K_DATE then set_str(Time.now.strftime('%m-%d-%Y').b)
    when K_TIME then set_str(Time.now.strftime('%H:%M:%S').b)
    when K_ERDEV
      if cur == '$'
        @curr_pos += 1
        set_str('')
      else
        fix_i(0)
      end
    when K_ENVIRON
      dollar
      expect('(')
      evaluate
      expect(')')
      if @vt == '$'
        set_str(env_get(@vs))
      else
        n = to_int
        pair = n >= 1 ? ENV.to_a[n - 1] : nil
        set_str(pair ? sub_str("#{pair[0].b}=#{pair[1].b}", 0, 255) : '')
      end
    when K_INPUT # INPUT$(n[,#f])
      dollar
      expect('(')
      n = eval_b
      err(5) if n == 0
      k = 0
      if accept(',')
        accept('#')
        k = check_file(eval_i, 'I')
      end
      expect(')')
      s = ''.b
      n.times do
        if k > 0
          err(62) if f_eof?(k)
          s << f_get(k)
        else
          s << get_key
        end
      end
      set_str(s)
    when K_STRING
      expect('(')
      n = eval_b
      expect(',')
      evaluate
      if @vt == '$'
        err(5) if @vs.empty?
        c = @vs[0]
      else
        c = to_byte.chr
      end
      expect(')')
      set_str(rep(c, n))
    when K_INSTR
      expect('(')
      evaluate
      n = 1
      if @vt != '$'
        n = to_int
        err(5) if n < 1 || n > 255
        expect(',')
        eval_s
      end
      s = @vs
      expect(',')
      find = eval_s
      expect(')')
      i = 0
      if n <= s.bytesize
        if find.empty?
          i = n
        else
          p = s.index(find, n - 1)
          i = p ? p + 1 : 0
        end
      end
      fix_i(i)
    when K_LEFT, K_RIGHT, K_MID
      expect('(')
      s = eval_s
      expect(',')
      n = eval_b
      i = 255
      if t == K_MID
        err(5) if n == 0
        i = eval_b if accept(',')
      end
      expect(')')
      case t
      when K_LEFT then set_str(sub_str(s, 0, n))
      when K_RIGHT then set_str(n >= s.bytesize ? s : sub_str(s, s.bytesize - n, n))
      else set_str(sub_str(s, n - 1, i))
      end
    when K_RND
      x = 1
      if accept('(')
        x = eval_n
        expect(')')
      end
      fix_val(do_rnd(x), '!')
    when K_POINT
      expect('(')
      x = eval_n
      if accept(',')
        y = eval_n
        expect(')')
        err(5) unless @in_graph
        i = scr_x(map_x(x))
        n = scr_y(map_y(y))
        if i < 0 || n < 0 || i >= @gw || n >= @gh
          fix_i(-1)
        else
          fix_i(log_color(get_pixel(i, n)))
        end
      else
        expect(')')
        case round_i(x)
        when 0 then fix_i(@glx)
        when 1 then fix_i(@gly)
        when 2 then fix_val(un_x(@glx), '!')
        when 3 then fix_val(un_y(@gly), '!')
        else err(5)
        end
      end
    when K_SCREEN # SCREEN(ligne,colonne[,z])
      expect('(')
      n = eval_i
      expect(',')
      k = eval_i
      i = 0
      i = eval_i if accept(',')
      expect(')')
      err(5) if n < 1 || n > 25 || k < 1 || k > @scr_w
      fix_i(i != 0 ? 7 : 32)
    when K_VARPTR then func_varptr
    when K_USR
      @curr_pos += 1 if digit?(cur)
      expect('(')
      evaluate
      expect(')')
      err(5) # Pas de langage machine
    when K_IOCTL
      @curr_pos += 1 if cur == '$'
      expect('(')
      accept('#')
      check_file(eval_i, ' ')
      expect(')')
      err(5)
    when K_LTRIM, K_RTRIM, K_TRIM
      expect('(')
      s = eval_s
      expect(')')
      s = lt(s) if t != K_RTRIM
      s = rt(s) if t != K_LTRIM
      set_str(s)
    when K_PLAY, K_PEN, K_STICK, K_STRIG, K_EXTERR
      expect('(')
      n = eval_i
      expect(')')
      err(5) if n < 0 || (t == K_STICK && n > 3) || (t == K_STRIG && n > 7) || (t == K_EXTERR && n > 3)
      fix_i(0)
    when 131..134, 136..158, 162..164, 205..210
      numeric_func(t)
    else
      syn_err
    end
  end

  VARPTR_CODES = { '%' => "\x02", '$' => "\x03", '!' => "\x04", '#' => "\x08" }.freeze

  def func_varptr
    str = cur == '$'
    @curr_pos += 1 if str
    expect('(')
    if !str && accept('#')
      n = check_file(eval_i, ' ')
      expect(')')
      fix_val(ptr_key("##{n}"), '!')
      return
    end
    r = get_var_ref
    expect(')')
    h = ptr_key(r.id)
    if str
      s = VARPTR_CODES[r.t] + (h & 255).chr + (h >> 8).chr
      @var_ptrs[s] = r
      set_str(s)
    else
      fix_val(h, '!')
    end
  end

  # Fonctions à un seul paramètre.
  def numeric_func(t)
    expect('(')
    accept('#') if t >= 162 && t <= 164
    evaluate
    expect(')')
    if t == K_LEN || t == K_VAL || t == 148 || (t >= 205 && t <= 207)
      err(13) if @vt != '$'
    elsif t != K_FRE && @vt == '$'
      err(13)
    end
    x = @vt == '$' ? 0 : @vn
    case t
    when 131 then fix_i(x <=> 0) # SGN
    when 132 then fix_val(x.floor, @vt) # INT
    when 133 then fix_val(x.abs, @vt) # ABS
    when 134
      err(5) if x < 0
      fix_val(Math.sqrt(x), '!')
    when 136 then fix_val(Math.sin(x), '!')
    when 137
      err(5) if x <= 0
      fix_val(Math.log(x), '!')
    when 138
      if x > 88.02969
        soft_err(6)
        fix_val(MAX_NUM, '!')
      else
        fix_val(Math.exp(x), '!')
      end
    when 139 then fix_val(Math.cos(x), '!')
    when 140 then fix_val(Math.cos(x) == 0 ? MAX_NUM : Math.sin(x) / Math.cos(x), '!')
    when 141 then fix_val(Math.atan(x), '!')
    when K_FRE then fix_val(60_000, '!')
    when 143 then fix_i(255) # INP
    when 144 then fix_i((graph_text? ? @g_col : @col) + 1)
    when K_LEN then fix_i(@vs.bytesize)
    when 146 then set_str(num_to_str(x, @vt))
    when K_VAL
      ok, v, c = scan_num(@vs, 0, true)
      ok ? fix_val(v, c) : fix_val(0, '!')
    when 148
      err(5) if @vs.empty?
      fix_i(@vs.getbyte(0))
    when 149 then set_str(to_byte.chr) # CHR$
    when 150 then fix_i(peek_b(word(x)))
    when 151 then set_str(rep(' ', to_byte))
    when 152, K_HEX
      l = round_i(x)
      err(6) if l < -32768 || l > 65535
      l += 65536 if l < 0
      set_str(num_base(l, t == K_HEX ? 16 : 8))
    when 154 then fix_i(@lp_col + 1)
    when 155 then fix_i(cint(x))
    when 156 then fix_val(x, '!')
    when 157 then fix_val(x, '#')
    when 158 then fix_val(x < 0 ? x.ceil : x.floor, @vt)
    when 162 # EOF
      n = check_file(to_int, ' ')
      case @files[n].mode
      when 'I' then fix_i(f_eof?(n) ? -1 : 0)
      when 'R' then fix_i(@files[n].eof ? -1 : 0)
      else fix_i(0)
      end
    when 163, 164 # LOC et LOF
      n = check_file(to_int, ' ')
      if t == 164
        fix_val(file_length(n), '!')
      elsif @files[n].mode == 'R'
        fix_val(@files[n].rec, '!')
      else
        fix_val(@files[n].cnt / 128, '!')
      end
    when 205
      err(5) if @vs.bytesize < 2
      v = @vs.getbyte(0) + @vs.getbyte(1) * 256
      fix_i(v > 32767 ? v - 65536 : v)
    when 206
      err(5) if @vs.bytesize < 4
      fix_val(mbf_to_num(@vs, 3), '!')
    when 207
      err(5) if @vs.bytesize < 8
      fix_val(mbf_to_num(@vs, 7), '#')
    when K_MKI
      n = to_int
      set_str((n & 255).chr + ((n >> 8) & 255).chr)
    when 209 then set_str(num_to_mbf(x, 3))
    when 210 then set_str(num_to_mbf(x, 7))
    else syn_err
    end
  end

  # ----- Sauts --------------------------------------------------------------------

  def goto_idx(i)
    err(8) unless @prog[i - 1]
    load_line(i)
    @curr_pos = 0
    @jumped = true
    out_s("[#{@prog[i - 1][0]}]") if @tron
  end

  def jump_to(n)
    found, i = find_line(n)
    err(8) unless found
    goto_idx(i)
  end

  def do_break(p)
    if @curr_line_ptr > 0 && @prog[@curr_line_ptr - 1]
      screen_msg("#{MSG_BREAK}#{MSG_AT_LINE}#{@prog[@curr_line_ptr - 1][0]}")
      @cont_ok = true
      @cont_ptr = @curr_line_ptr
      @cont_pos = p
      @cont_jump = true
    else
      screen_msg(MSG_BREAK)
    end
    @stop_exec = true
  end

  # ----- PRINT, PRINT USING et WRITE ------------------------------------------

  def fmt_num(x, b, a, fl)
    neg = x < 0
    x = x.abs.to_f
    i = [0, a].max
    w = b + a + 1 + (fl & 2 != 0 ? 1 : 0) + (fl & 97 != 0 ? 1 : 0)
    e = dg = 0
    if fl & 16 != 0
      w += 4
      dg = b
      dg -= 1 if fl & 97 == 0
      if x != 0
        e = (Math.log(x) / Math.log(10)).to_i - dg + 1
        m = x / 10.0**e
        while m >= 10.0**dg
          m /= 10
          e += 1
        end
        while m < 10.0**(dg - 1) && dg > 0
          m *= 10
          e -= 1
        end
        m = (m * 10.0**i + 0.5).floor / 10.0**i
        if m >= 10.0**dg
          m /= 10
          e += 1
        end
        x = m
      end
    end
    s = format("%.#{[50, i].min}f", x).b
    s = s[0, s.index('.')] if a < 0 && s.index('.')
    s = s[1..] if (b == 0 || (fl & 16 != 0 && dg == 0)) && s.start_with?('0.')
    if fl & 8 != 0
      p = s.index('.')
      d = p ? s[p..] : ''
      s = s[0, p] if p
      s = s.gsub(/\B(?=(...)+\z)/, ',') + d
    end
    s += "E#{e < 0 ? '-' : '+'}#{format('%02d', e.abs)}" if fl & 16 != 0
    s = "$#{s}" if fl & 2 != 0
    d = if neg
          '-'
        elsif fl & 33 != 0
          '+'
        elsif fl & 64 != 0
          ' '
        else
          ''
        end
    s = fl & 96 != 0 ? s + d : d + s
    return "%#{s}" if s.bytesize > w

    rep(fl & 4 != 0 ? '*' : ' ', w - s.bytesize) + s
  end

  # Position de la fin d'un champ \ \ commençant à j, ou nil.
  def backslash_end(f, j)
    q = j + 1
    q += 1 while f[q] == ' '
    f[q] == '\\' ? q : nil
  end

  # Indique si un champ de format commence à la position j
  def field_at?(f, j)
    n = f[j + 1]
    case f[j]
    when '!', '&', '#' then true
    when '\\' then !backslash_end(f, j).nil?
    when '.' then n == '#'
    when '+' then !n.nil? && '#.$*'.include?(n)
    when '$' then n == '$'
    when '*' then n == '*'
    else false
    end
  end

  # Affiche le texte littéral jusqu'au champ suivant ; retourne sa position
  def using_literal(f, p, wrap)
    l = f.bytesize
    loop do
      if p >= l
        return p unless wrap

        p = 0
      end
      return p if field_at?(f, p)

      p += 1 if f[p] == '_' && p < l - 1
      out_s(f[p])
      p += 1
    end
  end

  def do_using
    f = eval_s
    syn_err unless accept(';') || accept(',')
    err(5) unless (0...f.bytesize).any? { |j| field_at?(f, j) }
    p = 0
    no_nl = false
    loop do
      p = using_literal(f, p, true)
      evaluate
      c = f[p]
      if c == '!' || c == '&' || c == '\\'
        err(13) if @vt != '$'
        if c == '!'
          out_s("#{@vs} "[0, 1])
          p += 1
        elsif c == '&'
          out_s(@vs)
          p += 1
        else
          q = backslash_end(f, p)
          b = q - p + 1
          out_s((@vs + rep(' ', b))[0, b])
          p = q + 1
        end
      else
        err(13) if @vt == '$'
        fl = b = 0
        a = -1
        if f[p] == '+'
          fl = 1
          p += 1
        end
        if f[p, 3] == '**$'
          fl |= 6
          b = 2
          p += 3
        elsif f[p, 2] == '**'
          fl |= 4
          b = 2
          p += 2
        elsif f[p, 2] == '$$'
          fl |= 2
          b = 1
          p += 2
        end
        while f[p] == '#' || f[p] == ','
          fl |= 8 if f[p] == ','
          b += 1
          p += 1
        end
        if f[p] == '.'
          a = 0
          p += 1
          while f[p] == '#'
            a += 1
            p += 1
          end
        end
        if f[p, 4] == '^^^^'
          fl |= 16
          p += 4
        end
        if fl & 1 == 0
          if f[p] == '+'
            fl |= 32
            p += 1
          elsif f[p] == '-'
            fl |= 64
            p += 1
          end
        end
        out_s(fmt_num(@vn, b, a, fl))
      end
      if accept(';') || accept(',')
        if end_of_stmt?
          no_nl = true
          break
        end
      else
        syn_err unless end_of_stmt?
        using_literal(f, p, false)
        break
      end
    end
    out_ln unless no_nl
  end

  # Traite le « #n, » facultatif de PRINT et WRITE.
  def file_target
    @out_f = check_file(eval_i, 'O')
    syn_err if !accept(',') && !end_of_stmt?
  end

  def do_print(dev)
    @out_f = dev
    file_target if dev == 0 && accept('#')
    if accept_tok(K_USING)
      do_using
      return
    end
    no_nl = false
    w = out_width
    until end_of_stmt?
      c = next_ch
      no_nl = true
      n = tok_at(@curr_pos)
      if c == ';'
        @curr_pos += 1
      elsif c == ','
        @curr_pos += 1
        p = out_col
        if w < 255 && p >= w - w % 14 - 14
          out_ln
        else
          out_s(rep(' ', 14 - p % 14))
        end
      elsif n == K_TAB || n == K_SPC
        skip_tok
        p = eval_i
        expect(')')
        p = 0 if p < 0
        p -= 1 if n == K_TAB && p > 0
        p %= w if w < 255
        if n == K_SPC
          out_s(rep(' ', p))
        else
          col = out_col
          if p > col
            out_s(rep(' ', p - col))
          elsif p < col
            out_ln
            out_s(rep(' ', p))
          end
        end
      else
        no_nl = false
        evaluate
        if @vt == '$'
          s = @vs
        else
          s = num_to_str(@vn, @vt)
          p = out_col + s.bytesize
          s += ' ' if next_ch != ',' || (w < 255 && p >= w - w % 14 - 14) || (p + 1) % 14 != 0
        end
        p = out_col
        out_ln if w < 255 && p > 0 && p + s.bytesize > w
        out_s(s)
      end
    end
    out_ln unless no_nl
  end

  def do_write
    @out_f = 0
    file_target if accept('#')
    until end_of_stmt?
      evaluate
      out_s(@vt == '$' ? "\"".b + @vs + '"' : lt(num_to_str(@vn, @vt)))
      break unless accept(',') || accept(';')

      out_s(',')
    end
    out_ln
  end

  # ----- INPUT, LINE INPUT, DATA, READ et RESTORE -----------------------------

  def line_end?(c)
    c == "\r" || c == "\n" || c == "\x1A"
  end

  def file_input(is_line)
    n = check_file(eval_i, 'I')
    expect(',')
    begin
      r = get_var_ref
      err(62) if f_eof?(n)
      s = ''.b
      c = f_get(n)
      if is_line
        until line_end?(c)
          s << c
          c = f_get(n)
        end
      else
        c = f_get(n) while c == ' ' || c == "\r" || c == "\n"
        err(62) if c == "\x1A"
        if c == '"' && r.t == '$'
          c = f_get(n)
          while c != '"' && c != "\x1A"
            s << c
            c = f_get(n)
          end
          c = f_get(n)
          c = f_get(n) while c == ' '
        else
          while c != ',' && !line_end?(c) && (r.t == '$' || c != ' ')
            s << c
            c = f_get(n)
          end
          if r.t == '$'
            s = rt(s)
          else
            c = f_get(n) while c == ' '
          end
        end
        # Le caractère lu en trop sera relu
        @files[n].look = c if c != ',' && !line_end?(c)
      end
      f_get(n) if c == "\r" && f_peek(n) == "\n"
      s = sub_str(s, 0, 255)
      if r.t == '$'
        set_str(s)
      else
        ok, v, t = scan_num(s, 0, true)
        fix_val(ok ? v : 0, ok ? t : '!')
      end
      store_val(r)
    end while !is_line && accept(',')
  end

  def do_input(is_line)
    if accept('#')
      file_input(is_line)
      return
    end
    accept(';')
    prompt = ''.b
    if next_ch == '"'
      prompt = quoted
      if accept(';')
        prompt += '? ' unless is_line
      elsif !accept(',')
        syn_err
      end
    elsif !is_line
      prompt = '? '
    end
    var_pos = @curr_pos
    loop do
      @out_f = 0
      out_s(prompt)
      ln = edit_line
      if ln.nil?
        out_ln
        do_break(@stmt_pos)
        return
      end
      if is_line
        r = get_var_ref
        set_str(ln)
        store_val(r)
        return
      end
      # Une première passe vérifie la saisie, la seconde range les valeurs
      ok = true
      2.times do |pass|
        break unless ok

        @curr_pos = var_pos
        ok = input_pass(ln, pass)
      end
      return if ok

      out_s('?Recommencez depuis le début')
      out_ln
    end
  end

  def input_pass(ln, pass)
    p = 0
    len = ln.bytesize
    loop do
      r = get_var_ref
      p += 1 while p < len && ln[p] == ' '
      if r.t == '$'
        if p < len && ln[p] == '"'
          p += 1
          start = p
          p += 1 while p < len && ln[p] != '"'
          v = sub_str(ln, start, p - start)
          p += 1
          p += 1 while p < len && ln[p] == ' '
        else
          start = p
          p += 1 while p < len && ln[p] != ','
          v = rt(sub_str(ln, start, p - start))
        end
        set_str(v)
      else
        @vn = 0
        @vt = '!'
        if p < len && ln[p] != ','
          begin
            ok, v, t, p = scan_num(ln, p, true)
          rescue GwError
            return false
          end
          return false unless ok

          @vn = v
          @vt = t
        end
        p += 1 while p < len && ln[p] == ' '
        return false if r.t == '%' && (@vn < -32768 || @vn > 32767)
      end
      store_val(r) if pass == 1
      return p >= len unless accept(',')
      return false unless p < len && ln[p] == ','

      p += 1
    end
  end

  # Retourne la prochaine donnée d'un DATA, ou nil.
  def next_data
    while @data_ptr <= @prog.size
      num, text = @prog[@data_ptr - 1]
      len = text.bytesize
      p = @data_pos
      unless @data_in
        while p < len
          b = text.getbyte(p)
          if b == 0x22
            loop do
              p += 1
              break unless p < len && text[p] != '"'
            end
            p += 1
          elsif b == 0x27 || b == 0x80 + K_REM
            p = len
          elsif b == 0x80 + K_DATA
            @data_in = true
            p += 1
            break
          else
            p += b == 0xFF ? 2 : 1
          end
        end
        unless @data_in
          @data_ptr += 1
          @data_pos = 0
          next
        end
      end
      p += 1 while p < len && text[p] == ' '
      if p < len && text[p] == '"'
        p += 1
        q = p
        p += 1 while p < len && text[p] != '"'
        v = sub_str(text, q, p - q)
        p += 1 while p < len && text[p] != ',' && text[p] != ':'
      else
        q = p
        p += 1 while p < len && text[p] != ',' && text[p] != ':'
        v = rt(sub_str(text, q, p - q))
      end
      if p < len && text[p] == ','
        p += 1
      else
        @data_in = false
      end
      @data_pos = p
      @data_line = num
      return v
    end
    nil
  end

  def do_read
    begin
      r = get_var_ref
      v = next_data
      err(4) if v.nil?
      if r.t == '$'
        set_str(v)
      else
        @vn = 0
        @vt = '!'
        unless v.empty?
          ok, x, t, p = scan_num(v, 0, true)
          if !ok || p < v.bytesize
            @force_line = @data_line
            syn_err
          end
          @vn = x
          @vt = t
        end
      end
      store_val(r)
    end while accept(',')
  end

  def do_restore
    @data_ptr = 1
    @data_pos = 0
    @data_in = false
    return unless at_digit?

    found, i = find_line(parse_line_num)
    err(8) unless found
    @data_ptr = i
  end

  # ----- OPEN, CLOSE, FIELD, GET, PUT, LSET et RSET ----------------------------

  OPEN_WORDS = { 'OUTPUT' => 'O', 'APPEND' => 'A', 'RANDOM' => 'R' }.freeze
  OPEN_MODES = { 'I' => 'rb', 'O' => 'wb', 'A' => 'ab', 'R' => File::RDWR | File::CREAT }.freeze

  def do_open
    name = eval_s
    m = ' '
    rl = 128
    if accept_tok(K_FOR)
      if accept_tok(K_INPUT)
        m = 'I'
      else
        m = OPEN_WORDS[read_word] || syn_err
      end
      syn_err if read_word != 'AS'
      accept('#')
      n = eval_i
      if accept_tok(K_LEN)
        expect('=')
        rl = eval_i
      end
    else
      m = name[0].upcase unless name.empty?
      expect(',')
      accept('#')
      n = eval_i
      expect(',')
      name = eval_s
      rl = eval_i if accept(',')
    end
    err(52) if n < 1 || n > MAX_FILE
    err(55) if @files[n]
    err(5) if rl < 1 || rl > 32767
    err(54) unless OPEN_MODES.key?(m)
    name = find_file(name) if m == 'I' || m == 'R'
    err(io_error(name)) if name.empty? || File.directory?(name)
    begin
      h = File.open(name, OPEN_MODES[m])
      h.binmode
    rescue SystemCallError, IOError, ArgumentError
      err(io_error(name))
    end
    @files[n] = GwFile.new(h, m, 0, 0, nil, rl, "\0".b * rl, 0, false)
  end

  def do_close
    if end_of_stmt?
      close_all
      return
    end
    begin
      accept('#')
      n = eval_i
      err(52) if n < 1 || n > MAX_FILE
      close_file(n)
    end while accept(',')
  end

  def sync_fields(n)
    @fields.each { |f| f.ref.set(sub_str(@files[n].buf, f.ofs, f.len)) if f.f == n }
  end

  def do_field
    accept('#')
    n = check_file(eval_i, 'R')
    o = 0
    while accept(',')
      w = eval_b
      syn_err if read_word != 'AS'
      r = get_var_ref
      err(13) if r.t != '$'
      err(50) if o + w > @files[n].len
      drop_fields(0, r.id)
      @fields << Field.new(n, o, w, r)
      o += w
    end
    sync_fields(n)
  end

  def do_file_get_put(is_put)
    accept('#')
    n = check_file(eval_i, 'R')
    f = @files[n]
    rec = f.rec + 1
    rec = eval_n.floor if accept(',')
    err(63) if rec < 1 || rec > 16_777_215
    begin
      f.h.seek((rec - 1) * f.len)
      if is_put
        f.h.write(f.buf)
        f.h.flush
      else
        s = f.h.read(f.len) || ''.b
        f.eof = s.bytesize < f.len
        f.buf = s + "\0".b * (f.len - s.bytesize)
        sync_fields(n)
      end
    rescue SystemCallError, IOError
      err(57)
    end
    f.rec = rec
  end

  def do_lr_set(is_r)
    r = get_var_ref
    err(13) if r.t != '$'
    expect('=')
    v = eval_s
    field = @fields.reverse.find { |f| f.ref.id == r.id }
    l = field ? field.len : r.get.bytesize
    v = sub_str(v, 0, l)
    s = is_r ? v.rjust(l, ' ') : v.ljust(l, ' ')
    @files[field.f].buf[field.ofs, l] = s if field
    r.set(s)
  end

  # ----- BSAVE, BLOAD, CALL, PALETTE et WAIT ------------------------------------

  def do_bsave_load(is_load)
    name = eval_s
    s = @def_seg
    o = l = 0
    has_o = accept(',')
    o = word(eval_n) if has_o
    unless is_load
      expect(',')
      l = word(eval_n)
    end
    if is_load
      name = find_file(name)
      data = read_file(name)
      err(io_error(name)) if data.nil?
      err(54) if data.bytesize < 7 || data.getbyte(0) != 0xFD
      _, ho, hl = data[1, 6].unpack('v3')
      o = ho unless has_o
      [hl, data.bytesize - 7].min.times { |i| poke_b(o + i, data.getbyte(7 + i)) }
    else
      data = "\xFD".b + [s, o, l].pack('v3')
      l.times { |i| data << peek_b(o + i).chr }
      write_file(name, data)
    end
  end

  def do_call
    syn_err unless alpha?(next_ch)
    k = read_name
    err(13) if @vars.d.key?(k) && k.end_with?('$')
    if accept('(')
      begin
        get_var_ref
      end while accept(',')
      expect(')')
    end
    err(5) # Pas de langage machine
  end

  # Référence à un tableau (nom seul ou élément de départ).
  def arr_ref
    skip_sp
    p = @curr_pos
    syn_err unless alpha?(cur)
    k = read_name
    o = 0
    c = cur
    if c == '(' || c == '['
      @curr_pos = p
      r = get_var_ref
      o = r.k * ELEMENT_SIZE[r.t]
    end
    err(5) unless @arrays[k]
    [@arrays[k], o]
  end

  def set_pal(a, c)
    return unless @in_graph

    @palette[g_color(a) & 15] = c
    @g_dirty = true
  end

  def do_palette
    if end_of_stmt?
      reset_palette
      @g_dirty = true
      return
    end
    if accept_tok(K_USING)
      a, o = arr_ref
      err(13) if a.type != '%'
      err(5) if o + 32 > a.count * 2
      16.times do |i|
        c = get_int(a, o + i * 2)
        set_pal(i, c) if c >= 0 && c <= 63
      end
      return
    end
    a = eval_i
    expect(',')
    c = eval_i
    err(5) if a < 0 || a > 15 || c < -1 || c > 63
    set_pal(a, c) if c >= 0
  end

  def do_wait
    eval_n
    expect(',')
    eval_b
    eval_b if accept(',')
  end

  # ----- Affectations et déclarations -------------------------------------------

  def do_let
    r = get_var_ref
    expect('=')
    evaluate
    store_val(r)
  end

  def do_mid_stmt
    expect('(')
    r = get_var_ref
    err(13) if r.t != '$'
    expect(',')
    n = eval_b
    m = 255
    m = eval_b if accept(',')
    expect(')')
    expect('=')
    s = eval_s
    v = r.get
    err(5) if n == 0 || n > v.bytesize
    m = [m, s.bytesize, v.bytesize - n + 1].min
    v = v.dup
    v[n - 1, m] = sub_str(s, 0, m)
    r.set(v)
  end

  def do_dim
    begin
      syn_err unless alpha?(next_ch)
      k = read_name
      syn_err unless accept('(') || accept('[')
      d = []
      begin
        err(9) if d.size >= MAX_DIM
        d << eval_i
      end while accept(',')
      syn_err unless accept(')') || accept(']')
      err(10) if @arrays[k]
      make_arr(k, d)
    end while accept(',')
  end

  def do_erase
    begin
      syn_err unless alpha?(next_ch)
      k = read_name
      expect(')') if accept('(')
      err(5) unless @arrays.delete(k)
    end while accept(',')
  end

  def do_option
    syn_err if read_word != 'BASE'
    n = parse_line_num
    syn_err if n > 1
    err(10) unless @arrays.empty?
    @opt_base = n
  end

  def do_def
    if accept_tok(K_FN)
      err(12) if @curr_line_ptr == 0
      syn_err unless alpha?(next_ch)
      k = read_name
      @fns[k] = [@curr_line_ptr, @curr_pos]
      skip_stmt
    elsif accept_tok(K_USR)
      n = 0
      if digit?(cur)
        n = cur.to_i
        @curr_pos += 1
      end
      expect('=')
      eval_n
      @usr_def |= 1 << n
    else
      syn_err if read_word != 'SEG'
      @def_seg = 0
      @def_seg = word(eval_n) if accept('=')
    end
  end

  DEF_TYPES = { K_DEFSTR => '$', K_DEFINT => '%', K_DEFSNG => '!', K_DEFDBL => '#' }.freeze

  def do_def_type(t)
    begin
      d = next_ch
      syn_err unless alpha?(d)
      @curr_pos += 1
      e = d
      if accept('-')
        e = next_ch
        syn_err unless alpha?(e)
        @curr_pos += 1
      end
      (d.ord..e.ord).each { |c| @def_t[c.chr] = DEF_TYPES[t] }
    end while accept(',')
  end

  def do_swap
    a = get_var_ref
    expect(',')
    b = get_var_ref
    err(13) if a.t != b.t
    v = a.get
    a.set(b.get)
    b.set(v)
  end

  # ----- Boucles, sous-programmes et conditions ---------------------------------

  # Recherche du NEXT (ou WEND) correspondant, en sautant les blocs imbriqués.
  def scan_to(open, close)
    depth = 0
    loop do
      if @curr_pos >= @curr_line.bytesize
        return false if @curr_line_ptr == 0 || @curr_line_ptr >= @prog.size

        load_line(@curr_line_ptr + 1)
        @curr_pos = 0
        next
      end
      c = @curr_line[@curr_pos]
      if c == '"'
        skip_string
        next
      end
      if c == "'"
        @curr_pos = @curr_line.bytesize
        next
      end
      t = tok_at(@curr_pos)
      t > 0 ? skip_tok : @curr_pos += 1
      if t == K_REM
        @curr_pos = @curr_line.bytesize
      elsif t == K_DATA
        skip_data
      elsif t == open
        depth += 1
      elsif t == close
        if close == K_NEXT
          begin
            if alpha?(next_ch)
              @curr_pos += 1 while name_char?(cur)
              @curr_pos += 1 if type_char?(cur)
            end
            return true if depth == 0

            depth -= 1
          end while accept(',')
        else
          return true if depth == 0

          depth -= 1
        end
      end
    end
  end

  def do_next
    begin
      i = @for_stk.size
      err(1) if i == 0
      unless end_of_stmt?
        id = get_var_ref.id
        i -= 1 while i > 0 && @for_stk[i - 1].id != id
        err(1) if i == 0
      end
      @for_stk = @for_stk[0, i]
      f = @for_stk[i - 1]
      store_num(f.ref, f.ref.get + f.stp)
      v = f.ref.get
      if (f.stp >= 0 && v <= f.lim) || (f.stp < 0 && v >= f.lim)
        load_line(f.lp)
        @curr_pos = f.pos
        return
      end
      @for_stk.pop
    end while accept(',')
  end

  def do_for
    r = get_var_ref
    err(13) if r.t == '$'
    expect('=')
    x = eval_n
    expect_tok(K_TO)
    lim = eval_n
    stp = 1
    stp = eval_n if accept_tok(K_STEP)
    syn_err unless end_of_stmt?
    if r.t == '%'
      lim = cint(lim)
      stp = cint(stp)
    elsif r.t == '!'
      lim = sng(lim)
      stp = sng(stp)
    end
    store_num(r, x)
    id = r.id
    i = @for_stk.rindex { |f| f.id == id }
    @for_stk = @for_stk[0, i] if i
    err(7) if @for_stk.size >= MAX_FOR
    @for_stk << ForFrame.new(r, id, lim, stp, @curr_line_ptr, @curr_pos)
    v = r.get
    return unless (stp >= 0 && v > lim) || (stp < 0 && v < lim)

    @for_stk.pop
    err(26) unless scan_to(K_FOR, K_NEXT)
    do_next if accept(',')
  end

  def do_while
    p = @stmt_pos
    v = eval_n
    top = !@while_stk.empty? && @while_stk.last == [@curr_line_ptr, p]
    if v != 0
      unless top
        err(7) if @while_stk.size >= MAX_WHILE
        @while_stk << [@curr_line_ptr, p]
      end
    else
      @while_stk.pop if top
      err(29) unless scan_to(K_WHILE, K_WEND)
    end
  end

  def do_wend
    err(30) if @while_stk.empty?
    lp, pos = @while_stk.last
    load_line(lp)
    @curr_pos = pos
    @jumped = true
  end

  def gosub_frame(jmp, ev)
    GosubFrame.new(@curr_line_ptr, @curr_pos, @for_stk.size, @while_stk.size, jmp, ev)
  end

  def push_gosub(n)
    err(7) if @gosub_stk.size >= MAX_GOSUB
    frame = gosub_frame(false, 0)
    jump_to(n)
    @gosub_stk << frame
  end

  def do_return
    err(3) if @gosub_stk.empty?
    g = @gosub_stk.pop
    @for_stk = @for_stk.first(g.for_sp)
    @while_stk = @while_stk.first(g.while_sp)
    @ev_st[g.ev] = 1 if g.ev > 0 && @ev_st[g.ev] == 2
    if at_digit?
      jump_to(parse_line_num)
    else
      load_line(g.lp)
      @curr_pos = g.pos
      @jumped = g.jmp
    end
  end

  # Interception des événements : KEY(n), TIMER, COM(n), PEN, PLAY, STRIG(n)
  def ev_parse(t, is_on)
    x = 0
    if t != K_PEN && (is_on || (t != K_TIMER && t != K_PLAY))
      expect('(')
      x = eval_n
      expect(')')
    end
    n = round_i(x)
    case t
    when K_KEY
      err(5) if n < 1 || n > 20
      n
    when K_TIMER
      if is_on
        err(5) if x <= 0 || x > 86_400
        @timer_int = x
      end
      21
    when K_COM
      err(5) if n < 1 || n > 2
      21 + n
    when K_PEN then 24
    when K_PLAY then 25
    else
      err(5) if n < 0 || n > 6 || n.odd?
      26 + n / 2
    end
  end

  def do_ev_set(i)
    if accept_tok(K_ON)
      @ev_st[i] = 1
      @timer_ref = secs if i == 21
      raw_mode(true) if i <= 14
    elsif accept_tok(K_OFF)
      @ev_st[i] = 0
      @ev_pend[i] = false
    elsif accept_tok(K_STOP)
      @ev_st[i] = 2
    else
      syn_err
    end
  end

  # Déclenche un événement en attente : GOSUB implicite.
  def fire_event
    if @ev_st[21] == 1
      s = secs - @timer_ref
      s += 86_400 if s < 0
      if s >= @timer_int
        @ev_pend[21] = true
        @timer_ref = secs
      end
    end
    (1..29).each do |i|
      next unless @ev_pend[i] && @ev_st[i] == 1 && @ev_line[i] != 0

      @ev_pend[i] = false
      found, j = find_line(@ev_line[i])
      if @gosub_stk.size < MAX_GOSUB && found
        @gosub_stk << gosub_frame(true, i)
        @ev_st[i] = 2
        goto_idx(j)
      end
      return
    end
  end

  def do_on
    t = peek_tok
    if [K_KEY, K_TIMER, K_COM, K_PEN, K_PLAY, K_STRIG].include?(t)
      skip_tok
      n = ev_parse(t, true)
      expect_tok(K_GOSUB)
      l = parse_line_num
      err(8) if l != 0 && !find_line(l)[0]
      @ev_line[n] = l
      return
    end
    if accept_tok(K_ERROR)
      expect_tok(K_GOTO)
      l = parse_line_num
      if l == 0
        @on_err_line = 0
        if @in_handler
          @force_line = @err_lin
          err(@err_num)
        end
      else
        err(8) unless find_line(l)[0]
        @on_err_line = l
      end
      return
    end
    n = eval_i
    err(5) if n < 0 || n > 255
    is_sub = false
    if accept_tok(K_GOSUB)
      is_sub = true
    elsif !accept_tok(K_GOTO)
      syn_err
    end
    k = target = 0
    begin
      k += 1
      l = parse_line_num
      target = l if k == n
    end while accept(',')
    return if n == 0 || n > k

    is_sub ? push_gosub(target) : jump_to(target)
  end

  def do_if
    evaluate
    err(13) if @vt == '$'
    cond = @vn != 0
    accept(',')
    is_goto = accept_tok(K_GOTO)
    syn_err if !is_goto && !accept_tok(K_THEN)
    unless cond
      # Recherche du ELSE correspondant en tenant compte des IF imbriqués
      is_goto = false
      depth = 0
      loop do
        return if @curr_pos >= @curr_line.bytesize

        c = @curr_line[@curr_pos]
        if c == '"'
          skip_string
        elsif c == "'"
          @curr_pos = @curr_line.bytesize
        else
          t = tok_at(@curr_pos)
          t > 0 ? skip_tok : @curr_pos += 1
          if t == K_REM
            @curr_pos = @curr_line.bytesize
          elsif t == K_DATA
            skip_data
          elsif t == K_IF
            depth += 1
          elsif t == K_ELSE
            break if depth == 0

            depth -= 1
          end
        end
      end
    end
    if at_digit?
      jump_to(parse_line_num)
    elsif is_goto
      syn_err
    else
      @jumped = true
    end
  end

  # ----- Programme : effacement, chargement, sauvegarde -------------------------

  def reset_run
    @for_stk = []
    @gosub_stk = []
    @while_stk = []
    @data_ptr = 1
    @data_pos = 0
    @data_in = false
  end

  def clear_vars
    @fields = []
    @vars = Store.new
    @arrays = {}
    @fns = {}
    @var_ptrs = {}
    @ptr_keys = {}
  end

  def clear_all
    clear_vars
    @def_t = {}
    @opt_base = 0
    reset_run
    @rnd_x = 0x4FC752
    @on_err_line = 0
    @in_handler = false
    @cont_ok = false
    close_all
    @ev_st.fill(0)
    @ev_pend.fill(false)
    @ev_line.fill(0)
    @common_str = ','.dup
  end

  def add_ext(s)
    s.match?(%r{\.[^.\\/:]*\z}) ? s : "#{s}.BAS".b
  end

  BINARY_SIGNS = '>=<+-*/^'

  # Charge un programme enregistré en format binaire (en jetons).
  def load_binary(data)
    pos = 1 # Saute la signature FF
    len = data.bytesize
    pend = -1
    eof = false
    rb = lambda do
      if pend >= 0
        b = pend
        pend = -1
        next b
      end
      if pos >= len
        eof = true
        next 0
      end
      b = data.getbyte(pos)
      pos += 1
      b
    end
    rw = lambda do
      low = rb.call
      low + rb.call * 256
    end
    num = lambda do |t, k|
      buf = ''.b
      k.times { buf << rb.call.chr }
      x = mbf_to_num(buf, k - 1)
      s = lt(num_to_str(x, t))
      if t == '#' && !s.include?('D') && s.bytesize <= 8
        s += '#'
      elsif t == '!' && !s.include?('.') && !s.include?('E') && x.abs <= 32767
        s += '!'
      end
      s
    end
    loop do
      break if rw.call == 0

      n = rw.call
      s = ''.b
      lit = in_q = data_m = false
      loop do
        b = rb.call
        break if b == 0 || eof

        if lit || (in_q && b != 0x22)
          s << b.chr
        elsif b == 0x22
          in_q = !in_q
          s << '"'
        elsif data_m
          s << b.chr
          data_m = false if b == 0x3A
        else
          case b
          when 0x0B then s << '&O' << num_base(rw.call, 8)
          when 0x0C then s << '&H' << num_base(rw.call, 16)
          when 0x0D, 0x0E then s << rw.call.to_s
          when 0x0F then s << rb.call.to_s
          when 0x11..0x1B then s << (b - 0x11).to_s
          when 0x1C
            v = rw.call
            s << (v > 32767 ? v - 65536 : v).to_s
          when 0x1D then s << num.call('!', 4)
          when 0x1F then s << num.call('#', 8)
          when 0x3A
            b2 = rb.call
            if b2 == 0xA1
              s << tok_str(K_ELSE)
            elsif b2 == 0x8F
              # « :REM' » est la forme en jetons de l'apostrophe ; un « :REM »
              # ordinaire doit conserver son deux-points
              b3 = rb.call
              s << (b3 == 0xD9 ? "'".b : ':'.b + tok_str(K_REM))
              pend = b3 if b3 != 0xD9
              lit = true
            else
              s << ':'
              pend = b2
            end
          when 0x8F
            b2 = rb.call
            if b2 == 0xD9
              s << "'"
            else
              s << tok_str(K_REM)
              pend = b2
            end
            lit = true
          when 0x84
            s << tok_str(K_DATA)
            data_m = true
          when 0xE6..0xED then s << BINARY_SIGNS[b - 0xE6]
          when 0xF4 then s << '\\'
          when 0xD9 then s << "'"
          when 0xFD..0xFF
            b2 = rb.call - 0x81 + { 0xFD => 205, 0xFE => 165, 0xFF => 128 }[b]
            s << tok_str(b2) if b2 >= 128 && b2 <= 215
          else s << b.chr
          end
        end
      end
      store_line(n, sub_str(s, 0, 255))
      break if eof
    end
  end

  def load_program(name, merge)
    name = add_ext(name)
    path = find_file(name)
    data = read_file(path)
    err(io_error(path)) if data.nil?
    first = data.getbyte(0)
    @prog = [] unless merge
    if first == 0xFF
      err(54) if merge
      load_binary(data)
    else
      err(54) if first == 0xFE # Fichier protégé
      p = data.index("\x1A")
      data = data[0, p] if p
      data = data[3..] if data.start_with?("\xEF\xBB\xBF")
      data.split(/\r\n|\r|\n/).each do |raw|
        s = lt(sub_str(raw, 0, 255))
        next if s.empty?

        digits = s[/\A[0-9]+/]
        err(66) unless digits
        n = digits[0, 7].to_i
        syn_err if n > 65529
        store_line(n, crunch(lt(s[digits.size..])))
      end
    end
    @file_name = name
  end

  def do_save
    name = @file_name
    name = eval_s if !end_of_stmt? && next_ch != ','
    read_word if accept(',')
    err(64) if name.empty?
    name = add_ext(name)
    out = ''.b
    @prog.each { |n, text| out << "#{n} " << detok(text) << "\n" }
    err(io_error(name)) if File.directory?(name)
    write_file(name, out)
    @file_name = name
  end

  def parse_range
    a = 0
    b = 65535
    if at_digit?
      a = b = parse_line_num
      if accept('-')
        b = 65535
        b = parse_line_num if at_digit?
      end
    elsif accept('-')
      b = parse_line_num
    end
    [a, b]
  end

  def do_list(dev)
    a, b = parse_range
    @out_f = dev
    @prog.each do |n, text|
      next if n < a || n > b

      out_s("#{n} ")
      out_s(detok(text))
      out_ln
      if @break_flag
        @break_flag = false
        break
      end
    end
    @out_f = 0
    @stop_exec = true
  end

  def delete_range(a, b)
    n = @prog.size
    @prog.reject! { |l| l[0] >= a && l[0] <= b }
    n - @prog.size
  end

  def do_delete
    a, b = parse_range
    err(5) if delete_range(a, b) == 0
    clear_all
    @stop_exec = true
  end

  RENUM_REFS = [K_GOTO, K_GOSUB, K_THEN, K_ELSE, K_RESTORE, K_RESUME, K_RUN].freeze

  def do_renum
    first = 10
    old = 0
    step = 10
    first = parse_line_num if at_digit?
    if accept(',')
      old = parse_line_num if at_digit?
      step = parse_line_num if accept(',')
    end
    count = @prog.size
    i0 = find_line(old)[1]
    if step == 0 || (i0 > 1 && i0 <= count && @prog[i0 - 2][0] >= first) ||
       first + (count - i0) * step > 65529
      err(5)
    end
    texts = @prog.map { |num, text| renum_text(num, text.dup, first, step, i0) }
    texts.each_with_index { |s, i| @prog[i] = [@prog[i][0], s] }
    (i0..count).each { |i| @prog[i - 1] = [first + (i - i0) * step, @prog[i - 1][1]] }
    clear_all
    @stop_exec = true
  end

  # Remplace les numéros de ligne cités dans une ligne du programme.
  def renum_text(num, s, first, step, i0)
    p = 0
    while p < s.bytesize
      b = s.getbyte(p)
      if b == 0x22
        loop do
          p += 1
          break unless p < s.bytesize && s[p] != '"'
        end
        p += 1
        next
      end
      break if b == 0x27 || b == 0x80 + K_REM || b == 0x80 + K_DATA

      if b == 0xFF
        t = s.getbyte(p + 1) || 0
        p += 2
      else
        t = b - 0x80
        p += 1
      end
      next unless RENUM_REFS.include?(t)

      loop do
        p += 1 while s[p] == ' '
        break unless digit?(s[p])

        q = p
        p += 1 while digit?(s[p])
        n = s[q, [7, p - q].min].to_i
        found, j = find_line(n)
        if n <= 65529 && found
          if j >= i0
            u = (first + (j - i0) * step).to_s
            s[q, p - q] = u
            p = q + u.size
          end
        else
          screen_msg("Ligne #{n} indéfinie#{MSG_AT_LINE}#{num}")
        end
        p += 1 while s[p] == ' '
        break unless s[p] == ','

        p += 1
      end
    end
    s
  end

  # ----- Commandes du système de fichiers --------------------------------------

  # Fichiers correspondant à un nom DOS avec jokers : { nom => chemin }.
  def match_files(pattern)
    pattern = pattern.tr('\\', '/')
    pattern = "#{pattern.sub(%r{/+\z}, '')}/*".b if File.directory?(pattern)
    p = pattern.rindex('/')
    dir = if p.nil?
            '.'
          else
            p == 0 ? '/' : pattern[0, p]
          end
    mask = p ? pattern[(p + 1)..] : pattern
    mask = '*' if mask == '*.*'
    re = Regexp.new('\A' + Regexp.escape(mask).gsub('\*', '.*').gsub('\?', '.') + '\z', Regexp::IGNORECASE)
    found = {}
    dir_names(dir).each do |n|
      next unless n.match?(re)

      found[n] = p ? "#{dir.sub(%r{/+\z}, '')}/".b + n : n
    end
    found
  end

  def free_space
    fields = IO.popen(['df', '-Pk', '.'], err: File::NULL, &:read).lines.last.to_s.split
    fields[-3].to_i * 1024
  rescue SystemCallError
    0
  end

  def do_files
    pattern = '*.*'
    pattern = eval_s unless end_of_stmt?
    found = match_files(pattern)
    err(53) if found.empty?
    @out_f = 0
    out_s(Dir.pwd.b)
    out_ln
    found.each do |name, path|
      n = name
      i = n.index('.')
      if i && i > 0 && i <= 8 && n.bytesize - i - 1 <= 3
        n = n[0, i].ljust(8) + n[i..]
      elsif i.nil? && n.bytesize <= 8
        n = n.ljust(8)
      end
      n = n.ljust(12)
      n += '<DIR>' if File.directory?(path)
      n = "#{n.ljust(18)} "
      out_ln if out_col + n.bytesize > @scr_w
      out_s(n)
    end
    out_ln if out_col > 0
    out_s("#{free_space} octets libres")
    out_ln
  end

  def do_kill
    found = match_files(eval_s).values.reject { |f| File.directory?(f) }
    err(53) if found.empty?
    found.each do |f|
      File.delete(f)
    rescue SystemCallError
      err(70)
    end
  end

  def do_name
    old = eval_s
    syn_err if read_word != 'AS'
    new_name = eval_s
    old = find_file(old)
    err(53) unless File.exist?(old)
    err(58) if File.exist?(new_name)
    begin
      File.rename(old, new_name)
    rescue SystemCallError
      err(io_error(new_name))
    end
  end

  def do_dir(t)
    d = eval_s
    begin
      case t
      when K_CHDIR then Dir.chdir(d)
      when K_MKDIR then Dir.mkdir(d)
      else Dir.rmdir(d)
      end
    rescue SystemCallError, ArgumentError
      err(t == K_CHDIR ? 76 : 75)
    end
  end

  def do_shell
    c = ''
    c = eval_s unless end_of_stmt?
    raw_mode(false)
    c = Gem.win_platform? ? ENV['COMSPEC'].to_s : '/bin/sh' if c.empty?
    STDOUT.flush
    system(c)
  end

  # La valeur est seulement vérifiée : l'horloge du système n'est pas modifiée.
  def do_set_date_time(t)
    expect('=')
    s = eval_s
    m = s.match(%r{\A(\d*)[-/:]?(\d*)[-/:]?(\d*)})
    n = [m[1].to_i, m[2].to_i, m[3].to_i]
    if t == K_DATE
      err(5) if n[0] < 1 || n[0] > 12 || n[1] < 1 || n[1] > 31
    elsif n[0] > 23 || n[1] > 59 || n[2] > 59
      err(5)
    end
  end

  def do_randomize
    x = 0
    if end_of_stmt?
      loop do
        @out_f = 0
        out_s('Germe du générateur aléatoire (-32768 à 32767)? ')
        s = edit_line
        if s.nil?
          out_ln
          do_break(@stmt_pos)
          return
        end
        ok, x, _, p = scan_num(s, 0, true)
        break if ok && sub_str(s, p).strip.empty? && x >= -32768 && x <= 32767
      end
    else
      x = eval_n
    end
    @rnd_x = (@rnd_x & 0xFF) | ((round_i(x) & 0xFFFF) << 8)
    do_rnd(1)
  end

  # ----- Écran et clavier -------------------------------------------------------

  def do_cls
    eval_i unless end_of_stmt?
    if @in_graph
      if @view_on
        x1, y1, x2, y2 = view_rect
        bar(0, 0, x2 - x1, y2 - y1, 0)
      else
        @pix = {}
      end
      @g_text = {}
      @g_col = @g_row = 0
      @g_dirty = true
      STDOUT.write("\e[2J") if @tty_out
      return
    end
    clear_screen
    show_function_key if @key_function
  end

  ANSI_COLORS = [0, 4, 2, 6, 1, 5, 3, 7].freeze

  # Séquence ANSI d'une couleur DOS.
  def ansi_color(c, base)
    base + ANSI_COLORS[c & 7] + (c & 8 != 0 ? 60 : 0)
  end

  def do_color
    f = b = -1
    f = eval_i if !end_of_stmt? && next_ch != ','
    if accept(',')
      b = eval_i if !end_of_stmt? && next_ch != ','
      eval_i if accept(',')
    end
    err(5) if f > 31 || b > 15
    if @in_graph
      if @g_mode == 1
        @g_back = f & 15 if f >= 0
      else
        @g_fore = g_color(f) if f >= 0
        @g_back = b if b >= 0
      end
      @g_dirty = true
      return
    end
    ansi("#{f > 15 ? '5' : '25'};#{ansi_color(f & 15, 30)}m") if f >= 0
    ansi("#{ansi_color(b & 7, 40)}m") if b >= 0
  end

  def do_locate
    graph = graph_text?
    r = graph ? @g_row + 1 : @row
    c = (graph ? @g_col : @col) + 1
    r = eval_i if !end_of_stmt? && next_ch != ','
    if accept(',')
      c = eval_i if !end_of_stmt? && next_ch != ','
      while accept(',')
        eval_i if !end_of_stmt? && next_ch != ','
      end
    end
    if graph
      err(5) if r < 1 || r > 24 || c < 1 || c > @scr_w
      @g_row = r - 1
      @g_col = c - 1
      return
    end
    err(5) if r < @v_top || r > @v_bot || c < 1 || c > @scr_w
    if @tty_out
      STDOUT.write("\e[#{r};#{c}H")
    else
      # Sortie redirigée : on approche la position avec des espaces
      if r != @row || c - 1 < @col
        STDOUT.write("\n")
        @col = 0
      end
      STDOUT.write(' ' * (c - 1 - @col))
    end
    @row = r
    @col = c - 1
  end

  def do_key
    if next_ch == '('
      do_ev_set(ev_parse(K_KEY, false))
    elsif accept_tok(K_ON)
      @key_function = true
      show_function_key
    elsif accept_tok(K_OFF)
      @key_function = false
      show_function_key
    elsif accept_tok(K_LIST)
      (1..10).each do |n|
        out_s("F#{n} ".b + @key_list[n].delete("\r"))
        out_ln
      end
    else
      n = eval_i
      expect(',')
      s = eval_s
      err(5) if n < 1 || n > 10
      @key_list[n] = sub_str(s, 0, 15)
      show_function_key if @key_function
    end
  end

  def do_width
    if next_ch == '"' || next_ch == '#'
      skip_stmt
      return
    end
    n = eval_i
    eval_i if accept(',')
    err(5) if n != 40 && n != 80
    @scr_w = n
    @v_top = 1
    @v_bot = 24
    clear_screen
  end

  # ----- Son (sans carte son : seules les durées sont respectées) -------------

  # Attente en secondes, interrompue par Ctrl+C
  def pause(seconds)
    fin = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
    until @break_flag
      reste = fin - Process.clock_gettime(Process::CLOCK_MONOTONIC)
      break if reste <= 0

      sleep([reste, 0.05].min)
    end
  end

  def delay(ms)
    pause([ms, 3_600_000].min / 1000.0) if @tty_out && ms > 0
  end

  def do_sound
    f = eval_n
    expect(',')
    d = eval_n
    err(5) if (f < 37 && f != 0) || f > 32767 || d < 0 || d > 65535
    delay(d * 1000 / 18.2)
  end

  NOTE_OFFSETS = { 'A' => 9, 'B' => 11, 'C' => 0, 'D' => 2, 'E' => 4, 'F' => 5, 'G' => 7 }.freeze
  PLAY_STYLES = { 'N' => 7, 'L' => 8, 'S' => 6 }.freeze

  def play_str(s, depth)
    err(7) if depth > 8
    i = 0
    len = s.bytesize
    num = lambda do |fallback|
      i += 1 while s[i] == ' '
      if s[i] == '='
        v, i = sub_num(s, i + 1)
        next v
      end
      next fallback unless digit?(s[i])

      v = 0
      while digit?(s[i])
        v = v * 10 + s[i].to_i if v < 1000
        i += 1
      end
      v
    end
    while i < len
      c = s[i].upcase
      i += 1
      n = -2
      l = 0
      if NOTE_OFFSETS.key?(c)
        n = @p_oct * 12 + NOTE_OFFSETS[c]
        if i < len && '#+-'.include?(s[i])
          n += s[i] == '-' ? -1 : 1
          i += 1
        end
        l = num.call(@p_len)
      else
        case c
        when 'N'
          n = num.call(0) - 1
          l = @p_len
        when 'P', 'R'
          n = -1
          l = num.call(@p_len)
        when 'O' then @p_oct = num.call(4) % 7
        when '>' then @p_oct += 1 if @p_oct < 6
        when '<' then @p_oct -= 1 if @p_oct > 0
        when 'L' then @p_len = num.call(4)
        when 'T' then @p_tempo = num.call(120)
        when 'X'
          r, i = sub_ref(s, i)
          play_str(r.get, depth + 1) if r && r.t == '$'
        when 'M'
          if i < len
            m = s[i].upcase
            i += 1
            @p_style = PLAY_STYLES[m] if PLAY_STYLES.key?(m)
          end
        end
      end
      if @p_len < 1 || @p_len > 64 || @p_tempo < 32 || @p_tempo > 255
        @p_len = 4
        @p_tempo = 120
        err(5)
      end
      next unless n > -2

      l = @p_len if l < 1 || l > 64
      d = 240_000.0 / (@p_tempo * l)
      while s[i] == '.'
        d *= 1.5
        i += 1
      end
      delay(d)
    end
  end

  # ----- Graphiques ----------------------------------------------------------------

  def need_graph
    err(5) unless @in_graph
  end

  def pair
    expect('(')
    a = eval_n
    expect(',')
    b = eval_n
    expect(')')
    [a, b]
  end

  def parse_xy
    rel = accept_tok(K_STEP)
    a, b = pair
    if rel
      a += un_x(@glx)
      b += un_y(@gly)
    end
    [map_x(a), map_y(b)]
  end

  def opt_color
    return g_color(eval_i) if !end_of_stmt? && next_ch != ','

    @g_fore
  end

  def do_screen
    m = 0
    m = eval_i if next_ch != ','
    while accept(',')
      eval_i if !end_of_stmt? && next_ch != ','
    end
    if m == 0
      if @in_graph
        render_graph
        @in_graph = false
        @scr_w = 80
        @v_top = 1
        @v_bot = 24
        clear_screen
        show_function_key if @key_function
      end
      return
    end
    err(5) unless [1, 2, 7, 8, 9].include?(m)
    STDOUT.write("\e[2J") if !@in_graph && @tty_out
    @in_graph = true
    @view_on = @win_on = false
    @vox = @voy = 0
    @g_mode = m
    @gw = m == 1 || m == 7 ? 320 : 640
    @gh = m == 9 ? 350 : 200
    @g_fore = 15
    @g_fore = g_color(3) if m == 1
    @g_back = 0
    @scr_w = @gw / 8
    @glx = @gw / 2
    @gly = @gh / 2
    @g_col = @g_row = 0
    @pix = {}
    @g_text = {}
    reset_palette
    @g_dirty = true
  end

  def do_pset(is_set)
    need_graph
    x, y = parse_xy
    c = is_set ? @g_fore : 0
    c = g_color(eval_i) if accept(',')
    put_pixel(scr_x(x), scr_y(y), c)
    @glx = x
    @gly = y
  end

  def do_line
    need_graph
    x1 = @glx
    y1 = @gly
    x1, y1 = parse_xy if next_ch != '-'
    expect('-')
    @glx = x1
    @gly = y1
    x2, y2 = parse_xy
    c = @g_fore
    b = ''
    if accept(',')
      c = opt_color
      b = read_word if accept(',')
    end
    ax = scr_x(x1)
    ay = scr_y(y1)
    bx = scr_x(x2)
    by = scr_y(y2)
    case b
    when 'B' then rectangle(ax, ay, bx, by, c)
    when 'BF' then bar([ax, bx].min, [ay, by].min, [ax, bx].max, [ay, by].max, c)
    else draw_line(ax, ay, bx, by, c)
    end
    @glx = x2
    @gly = y2
  end

  def do_circle
    need_graph
    x, y = parse_xy
    expect(',')
    r = eval_n
    c = @g_fore
    a1 = 0
    a2 = 2 * Math::PI
    asp = 4.0 / 3 * @gh / @gw
    if accept(',')
      c = opt_color
      if accept(',')
        a1 = eval_n.abs if next_ch != ','
        if accept(',')
          a2 = eval_n.abs if next_ch != ','
          asp = eval_n if accept(',')
        end
      end
    end
    r = r * (v_wid - 1).to_f / (@wx2 - @wx1).abs if @win_on
    asp = 1 if asp <= 0
    rx = r
    ry = r * asp
    if asp > 1
      rx = r.to_f / asp
      ry = r
    end
    rx = [rx.abs, 4000].min
    ry = [ry.abs, 4000].min
    ellipse(scr_x(x), scr_y(y), ((a1 % 7) * 180 / Math::PI + 0.5).to_i,
            ((a2 % 7) * 180 / Math::PI + 0.5).to_i, rx.to_i, ry.to_i, c)
    @glx = x
    @gly = y
  end

  def do_paint
    need_graph
    x, y = parse_xy
    c = @g_fore
    b = -1
    if accept(',')
      c = opt_color
      b = g_color(eval_i) if accept(',')
    end
    b = c if b < 0
    vx1, vy1, vx2, vy2 = view_rect
    max_x = vx2 - vx1
    max_y = vy2 - vy1
    x = scr_x(x)
    y = scr_y(y)
    return if x < 0 || y < 0 || x > max_x || y > max_y

    free = lambda do |px, py|
      p = get_pixel(px, py)
      p != b && p != c
    end
    stack = [[x, y]]
    until stack.empty?
      x, y = stack.pop
      next unless free.call(x, y)

      xl = xr = x
      xl -= 1 while xl > 0 && free.call(xl - 1, y)
      xr += 1 while xr < max_x && free.call(xr + 1, y)
      draw_line(xl, y, xr, y, c)
      [-1, 1].each do |dy|
        next if y + dy < 0 || y + dy > max_y

        running = false
        (xl..xr).each do |i|
          f = free.call(i, y + dy)
          stack << [i, y + dy] if f && !running
          running = f
        end
      end
    end
  end

  DIRECTIONS = { 'U' => [0, -1], 'D' => [0, 1], 'L' => [-1, 0], 'R' => [1, 0],
                 'E' => [1, -1], 'F' => [1, 1], 'G' => [-1, 1], 'H' => [-1, -1] }.freeze

  def draw_str(s, depth)
    err(7) if depth > 8
    i = 0
    len = s.bytesize
    no_draw = no_move = false
    num = lambda do |fallback|
      i += 1 while s[i] == ' '
      neg = false
      if s[i] == '+' || s[i] == '-'
        neg = s[i] == '-'
        i += 1
      end
      if s[i] == '='
        v, i = sub_num(s, i + 1)
      elsif digit?(s[i])
        v = 0
        while digit?(s[i])
          v = v * 10 + s[i].to_i if v < 10_000
          i += 1
        end
      else
        v = fallback
      end
      neg ? -v : v
    end
    scaled = ->(v) { tdiv(v * @draw_scale, 4) }
    while i < len
      c = s[i].upcase
      i += 1
      case c
      when 'B' then no_draw = true
      when 'N' then no_move = true
      when 'C' then @g_fore = g_color(num.call(15))
      when 'S' then @draw_scale = num.call(4)
      when 'A' then num.call(0)
      when 'X'
        r, i = sub_ref(s, i)
        draw_str(r.get, depth + 1) if r && r.t == '$'
      end
      next if !DIRECTIONS.key?(c) && c != 'M'

      if c == 'M'
        i += 1 while s[i] == ' '
        rel = s[i] == '+' || s[i] == '-'
        x = num.call(rel ? 0 : @glx)
        x = @glx + scaled.call(x) if rel
        i += 1 if s[i] == ','
        y = num.call(rel ? 0 : @gly)
        y = @gly + scaled.call(y) if rel
      else
        n = scaled.call(num.call(1))
        x = @glx + DIRECTIONS[c][0] * n
        y = @gly + DIRECTIONS[c][1] * n
      end
      x = clip(x)
      y = clip(y)
      draw_line(scr_x(@glx), scr_y(@gly), scr_x(x), scr_y(y), @g_fore) unless no_draw
      unless no_move
        @glx = x
        @gly = y
      end
      no_draw = no_move = false
    end
  end

  # GET et PUT graphiques, au format du GW-BASIC.
  def do_graph_get_put(is_put)
    need_graph
    x1, y1 = parse_xy
    x2 = y2 = 0
    unless is_put
      expect('-')
      x2, y2 = parse_xy
    end
    expect(',')
    a, o = arr_ref
    act = K_XOR
    if is_put && accept(',')
      act = peek_tok
      syn_err unless [K_PSET, K_PRESET, K_AND, K_OR, K_XOR].include?(act)
      skip_tok
    end
    err(13) if a.type == '$'
    b = case @g_mode
        when 1 then 2
        when 2 then 1
        else 4
        end
    size = a.count * PACK_FORMAT[a.type][1]
    if is_put
      err(5) if o + 4 > size
      w = tdiv(get_int(a, o), b)
      h = get_int(a, o + 2)
      x2 = x1 + w - 1
      y2 = y1 + h - 1
    else
      x1, x2 = x2, x1 if x1 > x2
      y1, y2 = y2, y1 if y1 > y2
      w = x2 - x1 + 1
      h = y2 - y1 + 1
    end
    rb = (w * b + 7) / 8
    err(5) if w < 1 || h < 1 || 4 + rb * h > size - o || x1 < 0 || y1 < 0 || x2 >= @gw || y2 >= @gh
    unless is_put
      [w * b, h].each_with_index do |v, i|
        set_byte(a, o + 2 * i, v & 255)
        set_byte(a, o + 2 * i + 1, v >> 8)
      end
      (rb * h).times { |i| set_byte(a, o + 4 + i, 0) }
    end
    mask = (1 << b) - 1
    h.times do |y|
      w.times do |x|
        q = o + 4 + y * rb + x * b / 8
        e = 8 - b - (x * b) % 8
        c = log_color(get_pixel(scr_x(x1 + x), scr_y(y1 + y)))
        if is_put
          v = (get_byte(a, q) >> e) & mask
          c = case act
              when K_PSET then v
              when K_PRESET then ~v & mask
              when K_AND then c & v
              when K_OR then c | v
              else c ^ v
              end
          put_pixel(scr_x(x1 + x), scr_y(y1 + y), g_color(c))
        else
          set_byte(a, q, get_byte(a, q) | ((c & mask) << e))
        end
      end
    end
  end

  # VIEW [[SCREEN](x1,y1)-(x2,y2)[,[couleur][,bordure]]] et VIEW PRINT.
  def do_view
    if accept_tok(K_PRINT)
      t = 1
      b = 24
      unless end_of_stmt?
        t = eval_i
        expect_tok(K_TO)
        b = eval_i
      end
      err(5) if t < 1 || b > 24 || t > b
      @v_top = t
      @v_bot = b
      unless @in_graph
        ansi("#{t};#{b}r")
        ansi("#{t};1H")
        @row = t
        @col = 0
      end
      return
    end
    need_graph
    @view_on = false
    @vox = @voy = 0
    return if end_of_stmt?

    screen = accept_tok(K_SCREEN)
    x1, y1 = pair.map { |v| cint(v) }
    expect('-')
    x2, y2 = pair.map { |v| cint(v) }
    f = b = -1
    if accept(',')
      f = eval_i if !end_of_stmt? && next_ch != ','
      b = eval_i if accept(',')
    end
    x1, x2 = x2, x1 if x1 > x2
    y1, y2 = y2, y1 if y1 > y2
    err(5) if x1 < 0 || y1 < 0 || x2 >= @gw || y2 >= @gh
    rectangle(x1 - 1, y1 - 1, x2 + 1, y2 + 1, g_color(b)) if b >= 0
    @view_on = true
    @vx1 = x1
    @vy1 = y1
    @vx2 = x2
    @vy2 = y2
    bar(0, 0, x2 - x1, y2 - y1, g_color(f)) if f >= 0
    if screen
      @vox = x1
      @voy = y1
    end
    @glx = @vox + (x2 - x1) / 2
    @gly = @voy + (y2 - y1) / 2
  end

  # WINDOW [[SCREEN](x1,y1)-(x2,y2)]
  def do_window
    need_graph
    @win_on = false
    return if end_of_stmt?

    @win_scr = accept_tok(K_SCREEN)
    x1, y1 = pair
    expect('-')
    x2, y2 = pair
    err(5) if x1 == x2 || y1 == y2
    @wx1, @wx2 = [x1, x2].minmax
    @wy1, @wy2 = [y1, y2].minmax
    @win_on = true
  end

  # ----- COMMON et CHAIN -----------------------------------------------------

  def do_common
    begin
      syn_err unless alpha?(next_ch)
      k = read_name
      if accept('(')
        expect(')')
        k += '()'
      end
      @common_str << k << ',' if @common_str.bytesize + k.bytesize < 254
    end while accept(',')
  end

  def keep_common
    @fields = []
    @vars.d.select! { |k, _| @common_str.include?(",#{k},") }
    @arrays.select! { |k, _| @common_str.include?(",#{k}(),") }
  end

  def do_chain
    merge = accept_tok(K_MERGE)
    name = eval_s
    l = 0
    i = -1
    all = del = false
    a = b = 0
    if accept(',')
      if at_digit?
        l = parse_line_num
        i = 0
      end
      if accept(',')
        all = read_word == 'ALL' if peek_tok != K_DELETE && next_ch != ','
        if accept(',') || peek_tok == K_DELETE
          expect_tok(K_DELETE)
          a, b = parse_range
          del = true
        end
      end
    end
    if del
      delete_range(a, b)
      i = l != 0 ? 0 : -1
    end
    keep_common unless all || merge
    @common_str = ','.dup
    load_program(name, merge)
    @fns = {}
    reset_run
    if @prog.empty?
      @stop_exec = true
    elsif i >= 0
      jump_to(l)
    else
      goto_idx(1)
    end
  end

  def help_command
    KW.each do |w|
      next if w.empty?

      out_ln if out_col + 10 > @scr_w
      out_s(w.ljust(10))
    end
    out_ln
  end

  # ----- Exécution d'une instruction -----------------------------------------

  def exec_statement
    c = next_ch
    return if c == "\0" || c == ':'

    if c == "'"
      @curr_pos = @curr_line.bytesize
      return
    end
    if alpha?(c)
      do_let
      return
    end
    t = tok_at(@curr_pos)
    syn_err if t == 0
    skip_tok
    case t
    when K_END
      close_all
      @in_handler = false
      if @curr_line_ptr > 0
        @cont_ok = true
        @cont_ptr = @curr_line_ptr
        @cont_pos = @curr_pos
        @cont_jump = false
      end
      @stop_exec = true
    when K_FOR then do_for
    when K_NEXT then do_next
    when K_DATA then skip_data
    when K_INPUT then do_input(false)
    when K_DIM then do_dim
    when K_READ then do_read
    when K_LET then do_let
    when K_GOTO then jump_to(parse_line_num)
    when K_RUN then do_run
    when K_IF then do_if
    when K_RESTORE then do_restore
    when K_GOSUB then push_gosub(parse_line_num)
    when K_RETURN then do_return
    when K_REM, K_ELSE then @curr_pos = @curr_line.bytesize
    when K_STOP
      do_break(@curr_pos)
      @cont_jump = false
    when K_PRINT then do_print(0)
    when K_LIST then do_list(0)
    when K_NEW
      @prog = []
      clear_all
      @stop_exec = true
    when K_ON then do_on
    when K_MOTOR, K_LOCK, K_UNLOCK, K_LCOPY, K_PCOPY then skip_stmt
    when K_DEF then do_def
    when K_POKE, K_OUT
      x = eval_n
      expect(',')
      i = eval_b
      poke_b(word(x), i) if t == K_POKE
    when K_CONT
      err(17) unless @cont_ok
      load_line(@cont_ptr)
      @curr_pos = @cont_pos
      @jumped = @cont_jump
      @cont_ok = false
    when K_LPRINT then do_print(-1)
    when K_LLIST then do_list(-1)
    when K_WIDTH then do_width
    when K_TRON then @tron = true
    when K_TROFF then @tron = false
    when K_SWAP then do_swap
    when K_ERASE then do_erase
    when K_EDIT
      n = parse_line_num
      found, i = find_line(n)
      err(8) unless found
      @edit_buf = "#{n} ".b + detok(@prog[i - 1][1])
      @is_edit = true
      @stop_exec = true
    when K_ERROR
      i = eval_i
      err(5) if i < 1 || i > 255
      err(i)
    when K_RESUME then do_resume
    when K_DELETE then do_delete
    when K_AUTO
      @auto_line = @auto_step = 10
      @auto_line = parse_line_num if at_digit?
      @auto_step = parse_line_num if accept(',') && at_digit?
      @is_auto = true
      @stop_exec = true
    when K_RENUM then do_renum
    when K_DEFSTR, K_DEFINT, K_DEFSNG, K_DEFDBL then do_def_type(t)
    when K_LINE
      accept_tok(K_INPUT) ? do_input(true) : do_line
    when K_WHILE then do_while
    when K_WEND then do_wend
    when K_WRITE then do_write
    when K_OPTION then do_option
    when K_RANDOMIZE then do_randomize
    when K_OPEN then do_open
    when K_CLOSE then do_close
    when K_LOAD then do_load
    when K_MERGE
      load_program(eval_s, true)
      @stop_exec = true
    when K_SAVE then do_save
    when K_COLOR then do_color
    when K_CLS then do_cls
    when K_SOUND then do_sound
    when K_BEEP
      STDOUT.write("\x07") if @tty_out
      delay(250)
    when K_PSET, K_PRESET then do_pset(t == K_PSET)
    when K_SCREEN then do_screen
    when K_KEY then do_key
    when K_LOCATE then do_locate
    when K_HELP then help_command
    when K_SLEEP
      x = 1
      x = eval_n unless end_of_stmt?
      render_graph
      pause([x, 3600].min) if x > 0
    when K_MID then do_mid_stmt
    when K_FILES, K_CAT then do_files
    when K_SYSTEM
      @terminated = true
      @stop_exec = true
    when K_NAME then do_name
    when K_KILL then do_kill
    when K_RESET then close_all
    when K_CHAIN then do_chain
    when K_COMMON then do_common
    when K_CLEAR, K_CLR
      skip_stmt
      clear_all
    when K_FIELD then do_field
    when K_GET, K_PUT
      if next_ch == '(' || peek_tok == K_STEP
        do_graph_get_put(t == K_PUT)
      else
        do_file_get_put(t == K_PUT)
      end
    when K_LSET, K_RSET then do_lr_set(t == K_RSET)
    when K_BLOAD, K_BSAVE then do_bsave_load(t == K_BLOAD)
    when K_CALL, K_CALLS then do_call
    when K_PALETTE then do_palette
    when K_WAIT then do_wait
    when K_VIEW then do_view
    when K_WINDOW then do_window
    when K_TIMER, K_COM, K_PEN, K_STRIG
      if t == K_STRIG && next_ch != '('
        syn_err unless accept_tok(K_ON) || accept_tok(K_OFF)
      else
        do_ev_set(ev_parse(t, false))
      end
    when K_ENVIRON
      s = eval_s
      i = s.index('=')
      err(5) if i.nil? || i < 1 || @env.size >= 64
      @env[s[0, i].upcase] = s[(i + 1)..]
    when K_IOCTL
      accept('#')
      check_file(eval_i, ' ')
      expect(',')
      eval_s
      err(5)
    when K_DATE, K_TIME then do_set_date_time(t)
    when K_PAINT then do_paint
    when K_CIRCLE then do_circle
    when K_DRAW
      need_graph
      draw_str(eval_s, 0)
    when K_PLAY
      if [K_ON, K_OFF, K_STOP].include?(peek_tok)
        do_ev_set(25)
      else
        play_str(eval_s, 0)
      end
    when K_CHDIR, K_MKDIR, K_RMDIR then do_dir(t)
    when K_SHELL then do_shell
    else
      # Mot réservé connu mais mal placé, ou instruction non disponible
      err(KW[t] && !KW[t].empty? ? 2 : 73)
    end
  end

  def do_run
    i = -1
    if next_ch == '"'
      name = eval_s
      read_word if accept(',')
      load_program(name, false)
    elsif at_digit?
      i = parse_line_num
    end
    clear_all
    if @prog.empty?
      @stop_exec = true
    elsif i >= 0
      jump_to(i)
    else
      goto_idx(1)
    end
  end

  def do_load
    name = eval_s
    run_it = accept(',') && read_word == 'R'
    close_all unless run_it
    load_program(name, false)
    clear_vars
    reset_run
    @on_err_line = 0
    @cont_ok = false
    if run_it && !@prog.empty?
      goto_idx(1)
    else
      @stop_exec = true
    end
  end

  def do_resume
    err(20) unless @in_handler
    @in_handler = false
    if accept_tok(K_NEXT)
      load_line(@res_ptr)
      @curr_pos = @res_pos
      skip_stmt
      return
    end
    i = 0
    i = parse_line_num if at_digit?
    if i != 0
      jump_to(i)
    else
      load_line(@res_ptr)
      @curr_pos = @res_pos
      @jumped = true
    end
  end

  # Interception par ON ERROR, sinon affichage. Retourne vrai pour continuer.
  def handle_error(e)
    l = if @force_line >= 0
          @force_line
        elsif @stmt_ptr > 0 && @prog[@stmt_ptr - 1]
          @prog[@stmt_ptr - 1][0]
        else
          65535
        end
    @force_line = -1
    @err_num = e
    @err_lin = l
    @ev_depth = 0
    if @on_err_line != 0 && !@in_handler
      @in_handler = true
      @res_ptr = @stmt_ptr
      @res_pos = @stmt_pos
      begin
        jump_to(@on_err_line)
        return true
      rescue GwError => x
        e = x.code
      end
    end
    @in_handler = false
    screen_msg(err_text(e) + (l != 65535 ? "#{MSG_AT_LINE}#{l}" : ''))
    if e == 2 && l != 65535
      found, i = find_line(l)
      if found
        @edit_buf = "#{l} ".b + detok(@prog[i - 1][1])
        @is_edit = true
      end
    end
    @cont_ok = false
    false
  end

  # ----- Boucle d'exécution ----------------------------------------------------

  def execute
    @stop_exec = false
    loop do
      begin
        @poll_cnt = (@poll_cnt + 1) & 255
        if @poll_cnt & 15 == 0
          poll_key
          fire_event if @curr_line_ptr > 0
          if @in_graph && @g_dirty && Process.clock_gettime(Process::CLOCK_MONOTONIC) - @g_last > 0.25
            render_graph
          end
        end
        if @break_flag
          @break_flag = false
          do_break(@curr_pos)
          return
        end
        @stmt_ptr = @curr_line_ptr
        @stmt_pos = @curr_pos
        @ev_depth = 0
        @out_f = 0
        @jumped = false
        exec_statement
        return if @stop_exec

        unless @jumped
          c = next_ch
          if c == ':'
            @curr_pos += 1
          elsif c == "'" || tok_at(@curr_pos) == K_ELSE
            @curr_pos = @curr_line.bytesize
          elsif c != "\0"
            syn_err
          end
        end
        if next_ch == "\0"
          return if @curr_line_ptr == 0

          if @curr_line_ptr >= @prog.size
            err(19) if @in_handler
            close_all
            return
          end
          goto_idx(@curr_line_ptr + 1)
        end
      rescue GwError => e
        return unless handle_error(e.code)
      end
    end
  end

  # Traitement d'une ligne tapée au clavier.
  def process_line(s)
    s = lt(s)
    if s.empty?
      @show_ok = false
      return
    end
    digits = s[/\A[0-9]+/]
    if digits
      @show_ok = false
      p = digits.size
      n = digits[0, 7].to_i
      if n > 65529
        screen_msg(err_text(2))
        @show_ok = true
        return
      end
      if @is_auto
        s = s[0, p] + s[(p + 1)..] if s[p] == '*'
        @auto_line = n + @auto_step
      end
      s = lt(sub_str(s, p))
      if s.empty? && !find_line(n)[0]
        screen_msg(err_text(8))
        @show_ok = true
        return
      end
      begin
        store_line(n, crunch(s))
      rescue GwError => e
        screen_msg(err_text(e.code))
      end
      clear_all
    else
      @direct_line = crunch(s)
      load_line(0)
      @curr_pos = 0
      execute
      render_graph
      gr_new_line if graph_text? && @g_col > 0
    end
  end
end

if __FILE__ == $PROGRAM_NAME
  premier = ARGV[0].to_s
  if premier == '/?' || premier == '--help' || premier == '-h'
    puts "GWBASIC : Cette commande permet de lancer l'interpréteur de GWBASIC.\n\n"
    puts "Syntaxe : GWBASIC [fichier]\n\n"
    puts " fichier   Ce paramètre permet d'indiquer le nom du fichier BASIC."
    exit 0
  end
  if premier == '--version'
    puts "GWBASIC #{VERSION_GWBASIC} - Clone Ruby de corail, MS-DOS-0, GWBASIC-0"
    puts "Licence MIT\n\n"
    puts 'Écrit par Sylvain Maltais'
    exit 0
  end

  STDIN.binmode
  STDOUT.binmode
  STDOUT.sync = true

  basic = GwBasic.new
  # Ctrl+C interrompt le programme BASIC
  Signal.trap('INT') { basic.interrupt }
  begin
    basic.run(ARGV.last.to_s.b)
  rescue Errno::EPIPE
    # La sortie a été fermée
  ensure
    begin
      basic.restore_terminal
    rescue Errno::EPIPE
      # Plus rien à restaurer
    end
  end
end
