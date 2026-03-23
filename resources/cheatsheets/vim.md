# Vim/Vi Editor Cheatsheet

Quick reference guide for the Vim text editor.

---

## Modes

Vim operates in different modes:

| Mode | Description | Enter From Normal |
|------|-------------|------------------|
| **Normal** | Navigate and execute commands | `Esc` |
| **Insert** | Type text | `i`, `a`, `o`, etc. |
| **Visual** | Select text | `v`, `V`, `Ctrl+v` |
| **Command** | Execute ex commands | `:` |
| **Replace** | Overwrite text | `R` |

---

## Basic Movement (Normal Mode)

### Character-wise
```
h  - Move left
j  - Move down
k  - Move up
l  - Move right
```

### Word-wise
```
w  - Next word (start)
W  - Next WORD (whitespace-separated)
e  - Next word (end)
E  - Next WORD (end)
b  - Previous word
B  - Previous WORD
ge - Previous word end
```

### Line-wise
```
0  - Beginning of line
^  - First non-blank character
$  - End of line
g_ - Last non-blank character
```

### Screen-wise
```
H  - Top of screen (High)
M  - Middle of screen
L  - Bottom of screen (Low)
Ctrl+u - Scroll up half page
Ctrl+d - Scroll down half page
Ctrl+b - Scroll up full page (Back)
Ctrl+f - Scroll down full page (Forward)
zt - Move current line to top
zz - Move current line to center
zb - Move current line to bottom
```

### Document-wise
```
gg - Go to first line
G  - Go to last line
:n or nG - Go to line n
```

---

## Entering Insert Mode

| Key | Action |
|-----|--------|
| `i` | Insert before cursor |
| `I` | Insert at beginning of line |
| `a` | Append after cursor |
| `A` | Append at end of line |
| `o` | Open new line below |
| `O` | Open new line above |
| `s` | Substitute character (delete char and insert) |
| `S` | Substitute line (delete line and insert) |
| `C` | Change to end of line |
| `cc` | Change entire line |
| `cw` | Change word |

---

## Editing Commands

### Delete
```
x   - Delete character under cursor
X   - Delete character before cursor
dw  - Delete word
dd  - Delete line
D   - Delete to end of line
d$  - Delete to end of line
d0  - Delete to beginning of line
dgg - Delete from current line to beginning
dG  - Delete from current line to end
```

### Yank (Copy)
```
yw  - Yank word
yy  - Yank line
Y   - Yank line (synonym for yy)
y$  - Yank to end of line
ygg - Yank from current line to beginning
yG  - Yank from current line to end
```

### Put (Paste)
```
p  - Paste after cursor/line
P  - Paste before cursor/line
gp - Paste and move cursor after
```

### Change
```
cw  - Change word
cc  - Change line
C   - Change to end of line
c$  - Change to end of line
ciw - Change inner word
ci" - Change inside quotes
```

### Replace
```
r   - Replace single character
R   - Enter replace mode
~   - Toggle case
gu  - Make lowercase (guaw = word, guu = line)
gU  - Make uppercase (gUaw = word, gUU = line)
```

### Undo/Redo
```
u      - Undo
Ctrl+r - Redo
U      - Undo all changes on line
```

---

## Visual Mode

### Enter Visual Mode
```
v      - Character-wise visual
V      - Line-wise visual
Ctrl+v - Block-wise visual (column selection)
gv     - Re-select last visual selection
```

### Operations in Visual Mode
```
d  - Delete selection
y  - Yank selection
c  - Change selection
>  - Indent
<  - Un-indent
=  - Auto-indent
```

### Block Visual Mode (Ctrl+v)
```
1. Press Ctrl+v to enter block visual
2. Move to select columns
3. I  - Insert at beginning of all lines
4. A  - Append at end of all lines
5. c  - Change in all lines
6. d  - Delete in all lines

Example: Add # to multiple lines
Ctrl+v → Select lines → I → # → Esc
```

---

## Search and Replace

### Search
```
/pattern  - Search forward
?pattern  - Search backward
n         - Next match
N         - Previous match
*         - Search word under cursor (forward)
#         - Search word under cursor (backward)
:noh      - Clear search highlighting
```

### Find Character
```
f{char}  - Find next {char} on line
F{char}  - Find previous {char} on line
t{char}  - Till next {char} (before it)
T{char}  - Till previous {char}
;        - Repeat last f/F/t/T
,        - Repeat last f/F/t/T in opposite direction
```

### Replace
```
:s/old/new/        - Replace first occurrence on line
:s/old/new/g       - Replace all on line
:%s/old/new/g      - Replace all in file
:%s/old/new/gc     - Replace all with confirmation
:5,12s/old/new/g   - Replace in lines 5-12
:'<,'>s/old/new/g  - Replace in visual selection
```

### Global Commands
```
:g/pattern/d       - Delete lines matching pattern
:g!/pattern/d      - Delete lines NOT matching pattern
:v/pattern/d       - Same as :g!
:g/pattern/y A     - Yank matching lines to register a
```

---

## Registers

```
"ayy    - Yank line to register 'a'
"ap     - Paste from register 'a'
"Ayy    - Append line to register 'a'
:reg    - View all registers
:reg a  - View register 'a'
```

### Special Registers
```
""  - Unnamed register (default)
"0  - Last yank
"1-9 - Last 9 deletes
"-  - Small delete register
"+  - System clipboard (Linux)
"*  - Selection clipboard (Linux)
"%  - Current filename
":  - Last command
"/  - Last search
```

---

## Marks

```
ma      - Set mark 'a' at cursor
'a      - Jump to mark 'a'
`a      - Jump to exact position of mark 'a'
:marks  - List all marks
'.      - Jump to last edit
''      - Jump to previous position
```

### Automatic Marks
```
''  - Position before last jump
`.  - Last change
`"  - Last position when exiting file
`[  - Beginning of last change
`]  - End of last change
```

---

## Macros

```
qa       - Start recording macro to register 'a'
q        - Stop recording
@a       - Execute macro 'a'
@@       - Repeat last macro
100@a    - Execute macro 'a' 100 times
:reg a   - View macro 'a'
```

### Example Macro
```
qa          # Start recording to 'a'
I#<Space>   # Insert "# " at line start
j           # Move down
q           # Stop recording
5@a         # Apply to next 5 lines
```

---

## Windows and Tabs

### Windows (Splits)
```
:split  or :sp     - Horizontal split
:vsplit or :vs     - Vertical split
:sp filename       - Open file in horizontal split
:vs filename       - Open file in vertical split

Ctrl+w s          - Horizontal split
Ctrl+w v          - Vertical split
Ctrl+w q          - Close window
Ctrl+w o          - Close all other windows

Ctrl+w h/j/k/l    - Navigate between windows
Ctrl+w w          - Cycle through windows
Ctrl+w r          - Rotate windows

Ctrl+w +          - Increase height
Ctrl+w -          - Decrease height
Ctrl+w >          - Increase width
Ctrl+w <          - Decrease width
Ctrl+w =          - Equalize window sizes
```

### Tabs
```
:tabnew           - New tab
:tabnew file      - Open file in new tab
:tabclose         - Close tab
:tabonly          - Close all other tabs
:tabnext   or gt  - Next tab
:tabprev   or gT  - Previous tab
:tabmove n        - Move tab to position n
:tabs             - List all tabs
```

---

## File Operations

```
:e filename       - Edit file
:w                - Save file
:w filename       - Save as filename
:wq  or :x  or ZZ - Save and quit
:q                - Quit
:q!  or ZQ        - Quit without saving
:wa               - Save all buffers
:wqa              - Save all and quit

:r filename       - Insert file contents
:r !command       - Insert command output

:sav filename     - Save as and continue editing new file
:cd path          - Change directory
:pwd              - Print working directory
```

---

## Buffers

```
:ls  or :buffers  - List buffers
:b n              - Switch to buffer n
:b filename       - Switch to buffer by name
:bn               - Next buffer
:bp               - Previous buffer
:bd               - Delete buffer (close file)
:bd!              - Force delete buffer
:1,5bd            - Delete buffers 1-5
```

---

## Configuration (.vimrc)

### Essential Settings
```vim
" Enable syntax highlighting
syntax on

" Show line numbers
set number
set relativenumber

" Enable mouse
set mouse=a

" Indentation
set tabstop=4
set shiftwidth=4
set expandtab
set autoindent
set smartindent

" Search
set incsearch    " Incremental search
set hlsearch     " Highlight searches
set ignorecase   " Case insensitive
set smartcase    " Unless uppercase used

" Display
set showcmd      " Show command in status line
set showmatch    " Show matching brackets
set ruler        " Show cursor position
set cursorline   " Highlight current line

" Performance
set lazyredraw   " Don't redraw during macros

" Backups
set nobackup
set noswapfile

" Encoding
set encoding=utf-8

" Enable filetype plugins
filetype plugin indent on
```

### Key Mappings
```vim
" Leader key
let mapleader = ","

" Quick save
nnoremap <leader>w :w<CR>

" Quick quit
nnoremap <leader>q :q<CR>

" Clear search highlighting
nnoremap <leader>h :noh<CR>

" Move between splits
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" Navigate buffers
nnoremap <leader>n :bn<CR>
nnoremap <leader>p :bp<CR>

" Reselect visual block after indent
vnoremap < <gv
vnoremap > >gv

" Move lines up/down
nnoremap <A-j> :m .+1<CR>==
nnoremap <A-k> :m .-2<CR>==
```

---

## Advanced Features

### Code Folding
```
zf   - Create fold (visual mode)
zd   - Delete fold
zo   - Open fold
zc   - Close fold
zR   - Open all folds
zM   - Close all folds
zj   - Move to next fold
zk   - Move to previous fold
```

### Auto-completion (Insert Mode)
```
Ctrl+n       - Next completion
Ctrl+p       - Previous completion
Ctrl+x Ctrl+l - Line completion
Ctrl+x Ctrl+f - Filename completion
Ctrl+x Ctrl+o - Omni completion
```

### Spell Check
```
:set spell       - Enable spell check
:set nospell     - Disable spell check
:set spelllang=en_us
]s              - Next misspelled word
[s              - Previous misspelled word
z=              - Suggest corrections
zg              - Add to dictionary
zug             - Undo add to dictionary
```

### Diff Mode
```
vim -d file1 file2     - Open in diff mode
:diffsplit file        - Diff with another file
:diffthis              - Make current window diff
]c                     - Next diff
[c                     - Previous diff
do                     - Diff obtain (get from other)
dp                     - Diff put (put to other)
:diffupdate            - Refresh diff
```

---

## Command Line Tricks

### Ex Commands
```
:!command         - Execute shell command
:r !command       - Insert command output
:w !sudo tee %    - Save with sudo
:%!command        - Filter file through command

Examples:
:!ls              - Run ls
:r !date          - Insert current date
:%!sort           - Sort entire file
:%!jq .           - Format JSON
```

### Ranges
```
:10,20d           - Delete lines 10-20
:.,$d             - Delete from current line to end
:%d               - Delete all lines
:g/pattern/d      - Delete lines matching pattern
:'<,'>normal @a   - Execute macro on visual selection
```

---

## Common Tasks

### Copy Entire File to Clipboard
```
:%y+              # or gg"+yG
```

### Replace Tabs with Spaces
```
:set expandtab
:retab
```

### Remove Trailing Whitespace
```
:%s/\s\+$//e
```

### Sort Lines
```
:sort
:sort!            # Reverse sort
:sort u           # Sort and remove duplicates
```

### Increment/Decrement Numbers
```
Ctrl+a            # Increment number under cursor
Ctrl+x            # Decrement number under cursor
```

### Record and Execute Complex Edits
```
qa                # Start recording to register a
[your edits]
q                 # Stop recording
@a                # Execute
999@a             # Execute up to 999 times (stops on error)
```

---

## Plugins (via vim-plug)

### Install vim-plug
```bash
curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
    https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
```

### Example .vimrc with Plugins
```vim
call plug#begin('~/.vim/plugged')

Plug 'preservim/nerdtree'          " File explorer
Plug 'vim-airline/vim-airline'     " Status line
Plug 'tpope/vim-fugitive'          " Git integration
Plug 'junegunn/fzf.vim'            " Fuzzy finder
Plug 'dense-analysis/ale'          " Linting

call plug#end()

" NERDTree
nnoremap <leader>n :NERDTreeToggle<CR>

" FZF
nnoremap <leader>f :Files<CR>
nnoremap <leader>b :Buffers<CR>
```

### Install Plugins
```
:PlugInstall
:PlugUpdate
:PlugClean
```

---

## Troubleshooting

### Common Issues
```
:verbose set option?   - See where option was set
:scriptnames           - List loaded scripts
:echo $VIMRUNTIME      - Show runtime path
:messages              - View message history
```

### Recovery
```
vim -r filename        - Recover from swap file
:recover               - Recover current file
```

### Performance
```
:profile start profile.log
:profile func *
:profile file *
" Do slow operations
:profile pause
:qa!
" Check profile.log
```

---

## Quick Reference

| Action | Command |
|--------|---------|
| Save | `:w` |
| Quit | `:q` |
| Save & Quit | `:wq` or `ZZ` |
| Force Quit | `:q!` or `ZQ` |
| Undo | `u` |
| Redo | `Ctrl+r` |
| Copy line | `yy` |
| Paste | `p` |
| Delete line | `dd` |
| Find | `/pattern` |
| Replace all | `:%s/old/new/g` |
| Go to line 42 | `:42` or `42G` |
| Show line numbers | `:set number` |

---

## Resources

- `:help` - Vim's built-in help (extensive!)
- `:help user-manual` - User manual
- `:help quickref` - Quick reference
- `vimtutor` - Interactive tutorial (run in terminal)
- https://vim.rtorr.com/ - Online cheatsheet
- https://vimawesome.com/ - Plugin directory

---

**Pro Tip**: Run `vimtutor` in your terminal for an interactive 30-minute tutorial that covers the basics.
