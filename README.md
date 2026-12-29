# Corail-Red
Corail-Red est un suite d'utilitaires écrit en Ruby. Dans le même ordre d'idée que le projet <a href="https://github.com/gladir/corail">Corail</a> contenant une suite d'utilitaire le projet Corail-Red ce veut uniquement des utilitaires proposés pour le langage de programmation. De plus, il s'agit de script ayant pour but d'être exécuter en ligne de commande et non pas pour une page Web.

<h2>Liste des fichiers</h2>

Voici la liste des différents fichiers proposés dans Corail-Red :

<table>
		<tr>
			<th>Nom</th>
			<th>Description</th>
		</tr>
		<tr>
			<td><b>gwbasic.rb</b></td>
			<td>Cette commande permet de lancer l'interpréteur GW-BASIC.</td>
		</tr>
</table>

<h2>Utilisation</h2>

Chaque script est autonome : il ne demande que Ruby, sans aucune gemme ni bibliothèque à installer.

```bash
ruby gwbasic.rb
```

Pour charger et exécuter directement un programme BASIC (l'extension <code>.BAS</code> est ajoutée au besoin) :

```bash
ruby gwbasic.rb PROGRAMME.BAS
```

La commande <code>SYSTEM</code> permet de quitter l'interpréteur.
