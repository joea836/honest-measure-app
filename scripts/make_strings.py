#!/usr/bin/env python3
"""Writes HonestMeasure/Localizable.xcstrings (and the widget's copy) from the table below.

The app's English text doubles as the key. Each row is: English, Spanish, French.
Run from the repository root:  python3 scripts/make_strings.py
The script also checks that every piece of English text in the code has a row here.
"""
import glob
import json
import re
import sys

ROWS = [
    # Tabs and titles
    ("Calculator", "Calculadora", "Calculatrice"),
    ("Jobs", "Trabajos", "Travaux"),
    ("Tape", "Cinta", "Ruban"),
    # Widget
    ("Last answer", "Último resultado", "Dernier résultat"),
    ("LAST ANSWER", "ÚLTIMO RESULTADO", "DERNIER RÉSULTAT"),
    ("Your last answer from the tape, with one tap into the calculator or a job.", "Tu último resultado de la cinta, con un toque a la calculadora o a un trabajo.", "Votre dernier résultat du ruban, et la calculatrice ou un travail d'un seul geste."),
    ("Tap to measure", "Toca para medir", "Touchez pour mesurer"),
    ("Answers you finish with = show here.", "Los resultados que terminas con = aparecen aquí.", "Les résultats terminés par = s'affichent ici."),
    ("Open the calculator", "Abrir la calculadora", "Ouvrir la calculatrice"),
    ("STAIRS", "ESCALERAS", "ESCALIERS"),
    ("RAFTER", "CABRIO", "CHEVRON"),
    ("CONCRETE", "CONCRETO", "BÉTON"),
    ("Settings", "Ajustes", "Réglages"),
    ("Saved", "Guardados", "Enregistrés"),
    # Calculator
    ("Type a size, then FEET or INCH.", "Escribe una medida y pulsa PIES o PULG.", "Tapez une mesure, puis PI ou PO."),
    ("Type a size, then its unit.", "Escribe una medida y luego su unidad.", "Tapez une mesure, puis son unité."),
    ("Press C to start again.", "Pulsa C para empezar de nuevo.", "Appuyez sur C pour recommencer."),
    ("Copy", "Copiar", "Copier"),
    ("A length only adds to a length, and an area to an area.", "Una longitud solo se suma con otra longitud, y un área con otra área.", "Une longueur ne s'additionne qu'à une longueur, et une surface à une surface."),
    ("That calculation does not make a measurement.", "Ese cálculo no da una medida.", "Ce calcul ne donne pas une mesure."),
    ("Nothing can be divided by zero.", "No se puede dividir entre cero.", "On ne peut pas diviser par zéro."),
    # Keys
    ("FEET", "PIES", "PI"),
    ("INCH", "PULG", "PO"),
    ("NEXT", "SIGUIENTE", "SUIVANT"),
    ("Feet", "Pies", "Pieds"),
    ("Inch", "Pulgadas", "Pouces"),
    ("Decimal point", "Punto decimal", "Virgule décimale"),
    ("Fraction bar", "Barra de fracción", "Barre de fraction"),
    ("Meters", "Metros", "Mètres"),
    ("Centimeters", "Centímetros", "Centimètres"),
    ("Millimeters", "Milímetros", "Millimètres"),
    ("Yards", "Yardas", "Verges"),
    ("Plus", "Más", "Plus"),
    ("Minus", "Menos", "Moins"),
    ("Times", "Por", "Fois"),
    ("Divided by", "Dividido entre", "Divisé par"),
    ("Delete", "Borrar", "Effacer"),
    ("Clear", "Limpiar", "Tout effacer"),
    ("Equals", "Igual", "Égale"),
    ("Plus or minus", "Más o menos", "Plus ou moins"),
    ("Percent", "Por ciento", "Pour cent"),
    ("Metric keys", "Teclas métricas", "Touches métriques"),
    ("Feet and inch keys", "Teclas de pies y pulgadas", "Touches pieds et pouces"),
    ("Next", "Siguiente", "Suivant"),
    ("Hide keypad", "Ocultar teclado", "Masquer le clavier"),
    # Tape
    ("Nothing on the tape yet", "La cinta está vacía", "Rien sur le ruban"),
    ("Every calculation you finish with = is kept here. Tap one to use its answer again.", "Cada cálculo que terminas con = se guarda aquí. Toca uno para volver a usar su resultado.", "Chaque calcul terminé par = est gardé ici. Touchez-en un pour réutiliser son résultat."),
    ("OPEN CALCULATOR", "ABRIR CALCULADORA", "OUVRIR LA CALCULATRICE"),
    ("Clear the whole tape?", "¿Borrar toda la cinta?", "Effacer tout le ruban ?"),
    ("Clear tape", "Borrar la cinta", "Effacer le ruban"),
    ("This removes every calculation. Saved jobs are not touched.", "Se borran todos los cálculos. Los trabajos guardados no se tocan.", "Tous les calculs sont effacés. Les travaux enregistrés ne sont pas touchés."),
    ("Note", "Nota", "Note"),
    ("A word or two, so you know what this was.", "Una o dos palabras, para saber qué era.", "Un mot ou deux, pour savoir ce que c'était."),
    ("Kitchen wall", "Pared de la cocina", "Mur de la cuisine"),
    ("Save", "Guardar", "Enregistrer"),
    ("Cancel", "Cancelar", "Annuler"),
    # Jobs list and job screen
    ("Jobs you save are kept here, ready to open on site.", "Los trabajos que guardes quedan aquí, listos para abrir en la obra.", "Les travaux enregistrés restent ici, prêts à ouvrir sur le chantier."),
    ("This job has been deleted.", "Este trabajo se ha borrado.", "Ce travail a été supprimé."),
    ("Sample sizes until unlocked", "Medidas de ejemplo hasta desbloquear", "Mesures d'exemple jusqu'au déverrouillage"),
    ("These are sample sizes. Unlock the app to type your own.", "Estas son medidas de ejemplo. Desbloquea la app para escribir las tuyas.", "Ce sont des mesures d'exemple. Déverrouillez l'app pour taper les vôtres."),
    ("Unlock", "Desbloquear", "Déverrouiller"),
    ("METRIC", "MÉTRICO", "MÉTRIQUE"),
    ("Optional", "Opcional", "Facultatif"),
    ("Tap to type", "Toca para escribir", "Touchez pour taper"),
    ("Use in calculator", "Usar en la calculadora", "Utiliser dans la calculatrice"),
    ("Share cut list", "Compartir lista de cortes", "Partager la liste de coupe"),
    ("Save job", "Guardar trabajo", "Enregistrer le travail"),
    ("Name this job", "Nombre del trabajo", "Nom du travail"),
    ("Name", "Nombre", "Nom"),
    ("Saved. Find it under Jobs.", "Guardado. Está en Trabajos.", "Enregistré. Il est dans Travaux."),
    # Job names and summaries
    ("Right angle and rafter", "Ángulo recto y cabrio", "Angle droit et chevron"),
    ("Stairs", "Escaleras", "Escaliers"),
    ("Concrete", "Concreto", "Béton"),
    ("Spacing marks", "Marcas de separación", "Marques d'espacement"),
    ("Area and sheets", "Área y láminas", "Surface et feuilles"),
    ("Rise, run, diagonal, pitch and saw angles from any two.", "Altura, base, diagonal, pendiente y ángulos de corte a partir de dos datos.", "Hauteur, course, diagonale, pente et angles de coupe à partir de deux données."),
    ("Even steps from floor to floor, with the stringer length.", "Escalones iguales de piso a piso, con el largo de la zanca.", "Des marches égales d'un plancher à l'autre, avec la longueur du limon."),
    ("Slabs, footings and post holes, in volume and in bags.", "Losas, zapatas y hoyos para postes, en volumen y en sacos.", "Dalles, semelles et trous de poteau, en volume et en sacs."),
    ("Balusters, pickets and studs, with every pencil mark.", "Balaustres, tablas y montantes, con cada marca de lápiz.", "Barreaux, piquets et montants, avec chaque trait de crayon."),
    ("Floors and walls: area, sheets, edging and cost.", "Pisos y paredes: área, láminas, contorno y costo.", "Planchers et murs : surface, feuilles, pourtour et coût."),
    # Choices
    ("Shape", "Forma", "Forme"),
    ("Slab or footing", "Losa o zapata", "Dalle ou semelle"),
    ("Round column", "Columna redonda", "Colonne ronde"),
    ("Lay out by", "Repartir por", "Répartir par"),
    ("Equal gaps", "Espacios iguales", "Espaces égaux"),
    ("On center", "Centro a centro", "Centre à centre"),
    ("Sheet size", "Tamaño de lámina", "Format de feuille"),
    # Fields and hints
    ("Rise", "Altura", "Hauteur"),
    ("Straight up", "En vertical", "À la verticale"),
    ("Run", "Base", "Course"),
    ("Along the level", "En horizontal", "À l'horizontale"),
    ("Diagonal", "Diagonal", "Diagonale"),
    ("The rafter or brace", "El cabrio o la riostra", "Le chevron ou la contre-fiche"),
    ("Pitch", "Pendiente", "Pente"),
    ("Inches of rise in 12", "Pulgadas de altura por cada 12", "Pouces de hauteur sur 12"),
    ("Degrees from level", "Grados desde la horizontal", "Degrés par rapport à l'horizontale"),
    ("Total rise", "Altura total", "Hauteur totale"),
    ("Finished floor to finished floor", "De piso terminado a piso terminado", "De plancher fini à plancher fini"),
    ("Tallest step allowed", "Escalón más alto permitido", "Marche la plus haute permise"),
    ("From your building rules", "Según tu reglamento de construcción", "Selon votre code du bâtiment"),
    ("Tread depth", "Fondo de la huella", "Giron"),
    ("Front to back of one step", "Del frente al fondo de un escalón", "De l'avant à l'arrière d'une marche"),
    ("Extra for waste", "Extra por desperdicio", "Surplus pour les pertes"),
    ("Diameter", "Diámetro", "Diamètre"),
    ("Across the hole or form", "De lado a lado del hoyo o molde", "En travers du trou ou du coffrage"),
    ("Depth", "Profundidad", "Profondeur"),
    ("Top to bottom", "De arriba abajo", "De haut en bas"),
    ("Length", "Largo", "Longueur"),
    ("Width", "Ancho", "Largeur"),
    ("Thickness", "Espesor", "Épaisseur"),
    ("End to end", "De extremo a extremo", "D'un bout à l'autre"),
    ("Spacing", "Separación", "Espacement"),
    ("Center to center", "De centro a centro", "De centre à centre"),
    ("Opening", "Abertura", "Ouverture"),
    ("Post to post", "De poste a poste", "De poteau à poteau"),
    ("Width of one piece", "Ancho de una pieza", "Largeur d'une pièce"),
    ("A baluster or picket", "Un balaustre o una tabla", "Un barreau ou un piquet"),
    ("Widest gap allowed", "Espacio más ancho permitido", "Espace le plus large permis"),
    ("For fill, gravel or a topping", "Para relleno, grava o una capa", "Pour du remblai, du gravier ou une chape"),
    ("Price", "Precio", "Prix"),
    ("For one square foot", "Por un pie cuadrado", "Pour un pied carré"),
    ("For one square meter", "Por un metro cuadrado", "Pour un mètre carré"),
    # Prompts
    ("Type any two of rise, run, diagonal and pitch.", "Escribe dos de estos: altura, base, diagonal o pendiente.", "Tapez deux données parmi hauteur, course, diagonale et pente."),
    ("The diagonal has to be the longest side. Check the sizes.", "La diagonal tiene que ser el lado más largo. Revisa las medidas.", "La diagonale doit être le côté le plus long. Vérifiez les mesures."),
    ("Two sizes are enough. Clear one of rise, run or diagonal.", "Con dos medidas basta. Borra la altura, la base o la diagonal.", "Deux mesures suffisent. Effacez la hauteur, la course ou la diagonale."),
    ("Type the tallest step your building rules allow.", "Escribe el escalón más alto que permite tu reglamento.", "Tapez la marche la plus haute que permet votre code du bâtiment."),
    ("Type the depth of one tread.", "Escribe el fondo de una huella.", "Tapez le giron d'une marche."),
    ("Type the height from finished floor to finished floor.", "Escribe la altura de piso terminado a piso terminado.", "Tapez la hauteur de plancher fini à plancher fini."),
    ("Type the diameter and the depth.", "Escribe el diámetro y la profundidad.", "Tapez le diamètre et la profondeur."),
    ("Type the length, width and thickness.", "Escribe el largo, el ancho y el espesor.", "Tapez la longueur, la largeur et l'épaisseur."),
    ("Type the length to lay out.", "Escribe el largo que vas a repartir.", "Tapez la longueur à répartir."),
    ("Type the spacing, center to center.", "Escribe la separación, de centro a centro.", "Tapez l'espacement, de centre à centre."),
    ("Type the width of one piece.", "Escribe el ancho de una pieza.", "Tapez la largeur d'une pièce."),
    ("Type the widest gap your building rules allow.", "Escribe el espacio más ancho que permite tu reglamento.", "Tapez l'espace le plus large que permet votre code du bâtiment."),
    ("The piece is wider than the opening. Check the sizes.", "La pieza es más ancha que la abertura. Revisa las medidas.", "La pièce est plus large que l'ouverture. Vérifiez les mesures."),
    ("Type the opening, post to post.", "Escribe la abertura, de poste a poste.", "Tapez l'ouverture, de poteau à poteau."),
    ("Type the length and the width.", "Escribe el largo y el ancho.", "Tapez la longueur et la largeur."),
    # Answers
    ("Angle", "Ángulo", "Angle"),
    ("Plumb cut", "Corte a plomo", "Coupe d'aplomb"),
    ("The saw angle for the upright cut at the top.", "El ángulo de sierra para el corte vertical de arriba.", "L'angle de scie pour la coupe verticale du haut."),
    ("Level cut", "Corte a nivel", "Coupe de niveau"),
    ("The saw angle for the flat cut that sits on the wall.", "El ángulo de sierra para el corte plano que asienta en el muro.", "L'angle de scie pour la coupe à plat qui repose sur le mur."),
    ("Grade", "Pendiente en %", "Pente en %"),
    ("Total run", "Recorrido total", "Course totale"),
    ("Stringer", "Zanca", "Limon"),
    ("Steps up", "Escalones", "Marches à monter"),
    ("Counting the last step onto the top floor.", "Contando el último paso al piso de arriba.", "En comptant le dernier pas sur le plancher du haut."),
    ("Each step rises", "Cada escalón sube", "Chaque marche monte de"),
    ("Treads", "Huellas", "Girons"),
    ("Floor to floor along the slope. Allow extra for the cuts at each end.", "De piso a piso por la pendiente. Deja extra para los cortes de cada extremo.", "D'un plancher à l'autre le long de la pente. Prévoyez un surplus pour les coupes aux deux bouts."),
    ("Slope", "Inclinación", "Inclinaison"),
    ("Two steps plus a tread", "Dos escalones más una huella", "Deux hauteurs plus un giron"),
    ("Shorter than the usual comfort range. The steps may feel cramped.", "Menos que el rango cómodo habitual. Los escalones pueden sentirse apretados.", "Sous la plage de confort habituelle. Les marches peuvent sembler serrées."),
    ("Longer than the usual comfort range. The steps may feel like a stretch.", "Más que el rango cómodo habitual. Los escalones pueden sentirse largos.", "Au-dessus de la plage de confort habituelle. Les marches peuvent sembler longues."),
    ("Inside the usual comfort range.", "Dentro del rango cómodo habitual.", "Dans la plage de confort habituelle."),
    ("Height of each step from the lower floor", "Altura de cada escalón desde el piso de abajo", "Hauteur de chaque marche depuis le plancher du bas"),
    ("Stair rules differ from place to place. Check yours before you cut.", "Las reglas para escaleras cambian según el lugar. Revisa las tuyas antes de cortar.", "Les règles d'escalier varient d'un endroit à l'autre. Vérifiez les vôtres avant de couper."),
    ("Concrete to order", "Concreto a pedir", "Béton à commander"),
    ("Before waste", "Sin desperdicio", "Avant les pertes"),
    ("80 lb bags", "Sacos de 80 lb", "Sacs de 80 lb"),
    ("60 lb bags", "Sacos de 60 lb", "Sacs de 60 lb"),
    ("40 lb bags", "Sacos de 40 lb", "Sacs de 40 lb"),
    ("25 kg bags", "Sacos de 25 kg", "Sacs de 25 kg"),
    ("20 kg bags", "Sacos de 20 kg", "Sacs de 20 kg"),
    ("Bag counts use the usual yields printed on the bag. Check the bag you buy.", "Los sacos se calculan con el rendimiento habitual. Revisa el saco que compres.", "Le nombre de sacs suit le rendement habituel. Vérifiez le sac que vous achetez."),
    ("Pieces", "Piezas", "Pièces"),
    ("One at each end and one on every mark between.", "Una en cada extremo y una en cada marca intermedia.", "Une à chaque bout et une sur chaque marque entre les deux."),
    ("Last space", "Último espacio", "Dernier espace"),
    ("The end piece sits closer than the rest.", "La pieza del final queda más cerca que las demás.", "La pièce du bout est plus rapprochée que les autres."),
    ("Center of each piece from the start", "Centro de cada pieza desde el inicio", "Centre de chaque pièce depuis le début"),
    ("Gap", "Espacio", "Espace"),
    ("Every gap", "Cada espacio", "Chaque espace"),
    ("The same at both ends and between every piece.", "Igual en los dos extremos y entre cada pieza.", "Le même aux deux bouts et entre chaque pièce."),
    ("Near edge of each piece from the start", "Borde cercano de cada pieza desde el inicio", "Bord le plus proche de chaque pièce depuis le début"),
    ("Gap rules differ from place to place. Check yours before you fix anything.", "Las reglas de separación cambian según el lugar. Revisa las tuyas antes de fijar nada.", "Les règles d'espacement varient d'un endroit à l'autre. Vérifiez les vôtres avant de fixer quoi que ce soit."),
    ("Area", "Área", "Surface"),
    ("With waste", "Con desperdicio", "Avec les pertes"),
    ("Sheets", "Láminas", "Feuilles"),
    ("By area, with your waste added. Awkward rooms need more.", "Por área, con tu desperdicio sumado. Los cuartos irregulares necesitan más.", "Selon la surface, pertes comprises. Les pièces compliquées en demandent plus."),
    ("All the way round", "Todo el contorno", "Tout le tour"),
    ("For baseboard, trim or edging.", "Para zócalo, moldura o borde.", "Pour les plinthes, les moulures ou la bordure."),
    ("Volume to fill", "Volumen a rellenar", "Volume à remplir"),
    ("Cost", "Costo", "Coût"),
    ("Area with waste, times your price.", "Área con desperdicio, por tu precio.", "Surface avec pertes, multipliée par votre prix."),
    # Settings
    ("Units", "Unidades", "Unités"),
    ("Feet and inches", "Pies y pulgadas", "Pieds et pouces"),
    ("Metric", "Métrico", "Métrique"),
    ("Round fractions to", "Redondear fracciones a", "Arrondir les fractions au"),
    ("Measuring", "Medidas", "Mesures"),
    ("Answers always show in the other units as well, so there is nothing to convert.", "Los resultados siempre salen también en las otras unidades, así que no hay nada que convertir.", "Les résultats s'affichent toujours aussi dans les autres unités : rien à convertir."),
    ("Look", "Aspecto", "Apparence"),
    ("Night", "Noche", "Nuit"),
    ("Daylight", "Luz de día", "Plein jour"),
    ("Match the phone", "Igual que el teléfono", "Comme le téléphone"),
    ("Keep the screen awake", "Mantener la pantalla encendida", "Garder l'écran allumé"),
    ("Keys you can feel", "Teclas con vibración", "Touches avec vibration"),
    ("Screen", "Pantalla", "Écran"),
    ("Daylight is easier to read in full sun. Keeping the screen awake uses more battery.", "Luz de día se lee mejor a pleno sol. Mantener la pantalla encendida gasta más batería.", "Plein jour se lit mieux au grand soleil. Garder l'écran allumé consomme plus de batterie."),
    ("Every job is unlocked. Thank you.", "Todos los trabajos están desbloqueados. Gracias.", "Tous les travaux sont déverrouillés. Merci."),
    ("Unlock every job", "Desbloquear todos los trabajos", "Déverrouiller tous les travaux"),
    ("Restore purchase", "Restaurar compra", "Restaurer l'achat"),
    ("Purchase", "Compra", "Achat"),
    ("One payment. No subscription and no account.", "Un solo pago. Sin suscripción y sin cuenta.", "Un seul paiement. Sans abonnement ni compte."),
    ("Privacy", "Privacidad", "Confidentialité"),
    ("Version", "Versión", "Version"),
    ("Your calculations and jobs stay on this phone. Nothing is collected.", "Tus cálculos y trabajos se quedan en este teléfono. No se recopila nada.", "Vos calculs et vos travaux restent sur ce téléphone. Rien n'est collecté."),
    ("Done", "Listo", "OK"),
    # Unlock screen and purchases
    ("PAY ONCE.", "PAGA UNA VEZ.", "PAYEZ UNE FOIS."),
    ("KEEP IT FOR GOOD.", "ES TUYA PARA SIEMPRE.", "GARDEZ-LA POUR DE BON."),
    ("No subscription. No account. Works with no signal.", "Sin suscripción. Sin cuenta. Funciona sin señal.", "Sans abonnement. Sans compte. Fonctionne sans réseau."),
    ("Stairs, concrete, spacing marks and area jobs with your own sizes", "Escaleras, concreto, marcas de separación y áreas con tus propias medidas", "Escaliers, béton, marques d'espacement et surfaces avec vos propres mesures"),
    ("Save any job and open it again on site", "Guarda cualquier trabajo y ábrelo otra vez en la obra", "Enregistrez un travail et rouvrez-le sur le chantier"),
    ("Share a cut list with every pencil mark", "Comparte una lista de cortes con cada marca de lápiz", "Partagez une liste de coupe avec chaque trait de crayon"),
    ("Close", "Cerrar", "Fermer"),
    ("UNLOCK FOR %@", "DESBLOQUEAR POR %@", "DÉVERROUILLER POUR %@"),
    ("TRY AGAIN", "REINTENTAR", "RÉESSAYER"),
    ("The App Store can't be reached right now, so there is no price to show.", "Ahora no se puede conectar con el App Store, así que no hay precio que mostrar.", "L'App Store est injoignable pour l'instant : aucun prix à afficher."),
    ("The App Store could not confirm the purchase. Try Restore purchase in a minute.", "El App Store no pudo confirmar la compra. Prueba Restaurar compra en un minuto.", "L'App Store n'a pas pu confirmer l'achat. Essayez Restaurer l'achat dans une minute."),
    ("Waiting for approval. Every job unlocks as soon as it comes through.", "Esperando aprobación. Todos los trabajos se desbloquean en cuanto llegue.", "En attente d'approbation. Tous les travaux se déverrouillent dès qu'elle arrive."),
    ("The purchase did not go through. Check your connection and try again.", "La compra no se completó. Revisa tu conexión y vuelve a intentarlo.", "L'achat n'a pas abouti. Vérifiez votre connexion et réessayez."),
    ("The App Store could not be reached. Check your connection and try again.", "No se pudo conectar con el App Store. Revisa tu conexión y vuelve a intentarlo.", "L'App Store est injoignable. Vérifiez votre connexion et réessayez."),
    ("No purchase was found for this Apple account.", "No se encontró ninguna compra en esta cuenta de Apple.", "Aucun achat trouvé pour ce compte Apple."),
    ("Undo", "Deshacer", "Annuler"),
]

# British spellings and trade words, where they differ from the American English in the code.
BRITISH = {
    "Meters": "Metres",
    "Centimeters": "Centimetres",
    "Millimeters": "Millimetres",
    "On center": "On centre",
    "Center to center": "Centre to centre",
    "Center of each piece from the start": "Centre of each piece from the start",
    "Type the spacing, center to center.": "Type the spacing, centre to centre.",
    "For baseboard, trim or edging.": "For skirting, trim or edging.",
    "For one square meter": "For one square metre",
    "For fill, gravel or a topping": "For fill, screed or gravel",
    "Lay out by": "Set out by",
    "Type the length to lay out.": "Type the length to set out.",
    "Every calculation you finish with = is kept here. Tap one to use its answer again.": "Every sum you finish with = is kept here. Tap one to use its answer again.",
    "This removes every calculation. Saved jobs are not touched.": "This removes every sum. Saved jobs are not touched.",
    "Your calculations and jobs stay on this phone. Nothing is collected.": "Your sums and jobs stay on this phone. Nothing is collected.",
    "That calculation does not make a measurement.": "That sum does not make a measure.",
    "Finished floor to finished floor": "Finished floor to finished floor",
}

# Text in the code that is never shown as words to translate.
NOT_WORDS = {
    "C", "M", "CM", "MM", "FT", "IN", "YD", "M · MM", "FT · IN", "USD", "Fonts", "Name",
    "Living room floor", "Fascia", "Back door steps", "Deck rail, long side", "Garage slab", "Shed roof",
    # Joined to a bag size in the code ("80 lb" + " bags"); the whole label has its own row above.
    " bags",
    # The widgets' test page, which only the cloud test run sees.
    "Home Screen", "Lock Screen",
    # The app's short name, the same in every language.
    "HONEST CALC",
}


def english_in_code():
    """Every quoted piece of text in the app that reads like words."""
    found = set()
    files = (glob.glob("HonestMeasure/*.swift") + glob.glob("Shared/*.swift") + glob.glob("HonestMeasureWidget/*.swift")
             + glob.glob("MeasureEngine/Sources/ScreenModels/*.swift"))
    for path in files:
        if path.endswith("Theme.swift"):
            continue
        for line in open(path, encoding="utf-8"):
            if line.strip().startswith("//"):
                continue
            for match in re.finditer(r'"((?:[^"\\]|\\.)*)"', line):
                text = match.group(1).replace("\\n", "\n")
                text = re.sub(r"\\\(price\)", "%@", text)
                if "\\(" in text or text.startswith("-") or text.startswith("key-"):
                    continue
                looks_like_words = (" " in text and re.search(r"[A-Za-z]{3}", text)) or re.fullmatch(r"[A-Z][a-z]+", text)
                if looks_like_words:
                    found.add(text)
    return found


def main():
    known = {row[0] for row in ROWS}
    missing = sorted(english_in_code() - known - NOT_WORDS)
    strings = {}
    for english, spanish, french in ROWS:
        places = {
            "es": {"stringUnit": {"state": "translated", "value": spanish}},
            "fr": {"stringUnit": {"state": "translated", "value": french}},
        }
        if english in BRITISH and BRITISH[english] != english:
            places["en-GB"] = {"stringUnit": {"state": "translated", "value": BRITISH[english]}}
        strings[english] = {"localizations": places}
    catalog = {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}
    # The widget is a separate program on the phone, so it carries its own copy of the same text.
    for path in ("HonestMeasure/Localizable.xcstrings", "HonestMeasureWidget/Localizable.xcstrings"):
        with open(path, "w", encoding="utf-8") as out:
            json.dump(catalog, out, ensure_ascii=False, indent=2)
            out.write("\n")
    print(f"{len(strings)} pieces of text written.")
    if missing:
        print("Text in the code with no translation yet:")
        for text in missing:
            print("  " + repr(text))
        sys.exit(1)


if __name__ == "__main__":
    main()
