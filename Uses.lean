/-
Which proof uses which theorem, read from the compiled files.

    lake env lean --run Uses.lean targets.json OUT.json KEY ...

targets.json names the theorems of OpenAI's library that stand for the boxes and names of the graph on
https://arithmetictensorgeometry.org/dependencies#lean, and the lines drawn there. For every KEY this program follows the
proof term down to the axioms. It reports the axioms, works out which of the named theorems the proof goes through, leaves
out a line when a longer path already shows the use, as the graph does, and compares the result with the lines on the site.
-/
import Lean
open Lean

/-- A box or a name in the graph and the theorems that stand for it. -/
structure Node where
  key : String
  title : String
  constants : Array (Name × Name)          -- the file and the theorem
  deriving Inhabited

def readTheorem (j : Json) : Except String (Name × Name) := do
  return ((← j.getObjValAs? String "module").toName, (← j.getObjValAs? String "name").toName)

def readNode (j : Json) : Except String Node := do
  let constants ← (← (← j.getObjVal? "theorems").getArr?).mapM readTheorem
  return { key := ← j.getObjValAs? String "key", title := ← j.getObjValAs? String "title", constants }

/-- Everything that the kernel sees when it reads one declaration. -/
def used (env : Environment) (c : Name) : Array Name :=
  match env.checked.get.find? c with
  | some (.axiomInfo v)  => v.type.getUsedConstants
  | some (.defnInfo v)   => v.type.getUsedConstants ++ v.value.getUsedConstants
  | some (.thmInfo v)    => v.type.getUsedConstants ++ v.value.getUsedConstants
  | some (.opaqueInfo v) => v.type.getUsedConstants ++ v.value.getUsedConstants
  | some (.ctorInfo v)   => v.type.getUsedConstants
  | some (.recInfo v)    => v.type.getUsedConstants
  | some (.inductInfo v) => v.type.getUsedConstants ++ v.ctors.toArray
  | _                    => #[]

abbrev Table := Std.HashMap Name (Array Name)

/-- All declarations under the given ones. The table keeps what was looked up before. -/
partial def under (env : Environment) (start : Array Name) (table : Table) : NameHashSet × Table := Id.run do
  let mut seen : NameHashSet := {}
  let mut table := table
  let mut stack := start
  while !stack.isEmpty do
    let c := stack.back!
    stack := stack.pop
    if seen.contains c then continue
    seen := seen.insert c
    let next ← match table[c]? with
      | some a => pure a
      | none => do let a := used env c; table := table.insert c a; pure a
    for n in next do
      if !seen.contains n then stack := stack.push n
  return (seen, table)

def fail {α : Type} (s : String) : IO α := throw (IO.userError s)

/-- The declaration with this name in this file. A theorem that is private to its file has a longer name inside Lean. -/
def locate (env : Environment) (m c : Name) : IO Name := do
  let some real := [c, mkPrivateNameCore m c].find? env.contains | fail s!"{c} is not in {m}"
  let some i := env.getModuleIdxFor? real | fail s!"{c} has no file"
  unless env.header.moduleNames[i.toNat]! == m do fail s!"{c} is in {env.header.moduleNames[i.toNat]!}, not in {m}"
  return real

def main (args : List String) : IO UInt32 := do
  let file :: out :: keys := args | fail "usage: Uses.lean targets.json OUT.json KEY ..."
  let json ← IO.ofExcept (Json.parse (← IO.FS.readFile file))
  let all ← IO.ofExcept ((← IO.ofExcept (json.getObjVal? "nodes")).getArr? >>= (·.mapM readNode))
  let lines ← IO.ofExcept (json.getObjValAs? (Array (Array String)) "lines")
  for k in keys do
    unless all.any (·.key == k) do fail s!"no theorem is called {k} in {file}"
  let nodes := all.filter fun n => keys.contains n.key
  let modules := nodes.foldl (init := (#[] : Array Name)) fun a n =>
    n.constants.foldl (init := a) fun a (m, _) => if a.contains m then a else a.push m
  initSearchPath (← findSysroot)
  let env ← importModules (modules.map fun m => { module := m }) {} (trustLevel := 0)
  IO.println s!"{env.header.moduleNames.size} files loaded, {modules.size} of them named in {file}"
  let found ← nodes.mapM fun n => n.constants.mapM fun (m, c) => locate env m c
  let mut table : Table := {}
  let mut sets : Array NameHashSet := #[]
  let mut report : Array Json := #[]
  let mut bad := false
  for n in nodes, cs in found do
    let (s, t) := under env cs table
    table := t
    sets := sets.push s
    let mut assumed := #[]
    let mut own := 0
    let mut files : NameHashSet := {}
    for c in s.toArray do
      if let some (.axiomInfo _) := env.checked.get.find? c then assumed := assumed.push c
      if let some i := env.getModuleIdxFor? c then
        let m := env.header.moduleNames[i.toNat]!
        if m.getRoot == `OAI then own := own + 1; files := files.insert m
    let axioms := assumed.qsort Name.lt
    let extra := axioms.filter fun a => !([``propext, ``Classical.choice, ``Quot.sound].contains a)
    if !extra.isEmpty then bad := true
    let word := if extra.isEmpty then "only the three standard axioms" else s!"FURTHER AXIOMS {extra}"
    IO.println s!"{n.title}: {word}; {own} declarations in {files.size} files of the library"
    report := report.push <| Json.mkObj [("key", n.key), ("title", n.title),
      ("theorems", toJson (cs.map fun c => (privateToUserName c).toString)),
      ("axioms", toJson (axioms.map (·.toString))), ("declarations", toJson own), ("files", toJson files.size)]
  -- a node uses another one when its proofs reach one of the theorems that stand for the other
  let size := nodes.size
  let uses (i k : Nat) : Bool := i != k && found[k]!.any fun c => sets[i]!.contains c
  let mut drawn : Array (Array String) := #[]
  for i in [0:size] do
    for k in [0:size] do
      if uses i k && uses k i then fail s!"{nodes[i]!.key} and {nodes[k]!.key} use each other"
      if uses i k && !(List.range size).any (fun j => uses i j && uses j k) then
        drawn := drawn.push #[nodes[i]!.key, nodes[k]!.key]
  let expected := lines.filter fun l => l.all keys.contains
  let missing := expected.filter fun l => !drawn.contains l
  let new := drawn.filter fun l => !expected.contains l
  IO.println ""
  for l in drawn do IO.println s!"{l[0]!} uses {l[1]!}"
  IO.println ""
  IO.println s!"{drawn.size} lines from Lean, {expected.size} lines on the site between the same theorems"
  for l in missing do IO.println s!"ONLY ON THE SITE: {l[0]!} uses {l[1]!}"
  for l in new do IO.println s!"ONLY IN LEAN: {l[0]!} uses {l[1]!}"
  if missing.isEmpty && new.isEmpty then IO.println "They agree." else bad := true
  -- places where one theorem meets another through an assumption, which the lines alone do not show
  let mut joints : Array Json := #[]
  for j in ← IO.ofExcept ((← IO.ofExcept (json.getObjVal? "joints")).getArr?) do
    let (m, c) ← IO.ofExcept (j.getObjVal? "from" >>= readTheorem)
    let (m', c') ← IO.ofExcept (j.getObjVal? "to" >>= readTheorem)
    unless [m, m'].all env.header.moduleNames.contains do continue
    let (s, t) := under env #[← locate env m c] table
    table := t
    let holds := s.contains (← locate env m' c')
    unless holds do bad := true
    let says ← IO.ofExcept (j.getObjValAs? String "says")
    IO.println s!"{if holds then "Yes" else "NOT SO"}: {says}"
    joints := joints.push <| Json.mkObj [("says", says), ("holds", holds)]
  IO.FS.writeFile out <| (Json.mkObj [("theorems", Json.arr report), ("lines", toJson drawn),
    ("only on the site", toJson missing), ("only in Lean", toJson new), ("joints", Json.arr joints)]).pretty ++ "\n"
  return if bad then 1 else 0
