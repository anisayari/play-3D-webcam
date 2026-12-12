# Workout Tracker (iOS)

Projet SwiftUI pour suivre repetitions et poids par exercice, avec import JSON de programmes.

## Demarrage en CLI
1. Generer le projet Xcode (deja fait): `xcodegen generate`
2. Build sur simulateur (exemple iPhone 15): `xcodebuild -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -destination 'platform=iOS Simulator,name=iPhone 15' build`
3. Pour installer sur un iPhone, il faut signer le bundle ID dans Xcode (ou utiliser une equipe de dev)

## Demarrage via Xcode
1. Ouvrir `WorkoutTracker.xcodeproj`
2. Choisir un simulateur ou un iPhone et Run

## Import JSON
Utiliser le bouton `Import JSON` dans l'ecran Programmes. Le format accepte:
- un programme unique
- un tableau de programmes
- un objet `{ "programs": [...] }`
- un format detaille avec `program_name`, `schedule`, `sessions`, etc. (exemple fourni par toi)

Exemple: `Resources/program.sample.json`

## Notes
- L'app force un theme noir/blanc et une UI simple
- Ecran Jour: mode session inline (series, poids/reps editables + boutons +/- + checkmark)
- Les images de preview de programme sont generees dans l app et partageables via ShareLink
- Icones exercices: par defaut SF Symbols; si tu ajoutes des images dans Assets avec le nom exact de l'exercice, elles seront utilisees
- Quand tu ajoutes un nouveau fichier Swift, relance `xcodegen generate`

### Contrôles de l’import

Le tableau et l’objet `programs` peuvent combiner les deux formats. Chaque
programme doit porter un nom. Une entrée mal formée annule tout l’import.
Dans le format détaillé, `sets` accepte un entier positif ou nul, éventuellement
entre guillemets. Une plage comme `"3-4"` serait ambiguë pour le nombre de séries.
Pour `reps`, une plage comme `"8-12"` conserve le texte dans les notes et initialise
chaque série à huit répétitions. La limite de 10 000 séries par import inclut les
séances répétées dans le calendrier. Un exercice sans série compte pour une unité.

L’application conserve une copie du fichier local illisible avant toute nouvelle
écriture, sous le nom `workout-recovery-<UUID>.json` dans le dossier Documents.

Depuis la racine du projet, les modèles et les imports peuvent être testés avec
Swift 5.7 ou plus récent sans lancer le simulateur.

```sh
swiftc Models/WorkoutProgram.swift Models/AppData.swift Store/ProgramImport.swift \
  Tests/ProgramImportChecks.swift -o /tmp/workout-import-checks
/tmp/workout-import-checks
```
