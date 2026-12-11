# Journal des opérations sur la base et la mise en ligne

Chaque écriture sur la vraie base ou sur la page en ligne est faite avec l'accord du propriétaire, après un export JSON de sa part.

## 10 décembre 2026 : lot 1 (sécurité)

**Avant :** l'état relevé figure dans [etat-avant-lot-1.md](etat-avant-lot-1.md). Chaque table avait une règle « acces libre » ; les rôles anon et authenticated avaient tous les droits ; la base ne comptait aucun compte.

**Réglages de connexion** (Supabase > Authentication) :
- Inscriptions : d'ouvertes, elles sont passées à fermées (« Allow new users to sign up » désactivé). Vérifié de l'extérieur : `disable_signup = true`.
- Site URL : `http://localhost:3000` remplacé par l'adresse de l'application. La liste des redirections, vide jusque-là, contient désormais cette même adresse.
- Compte du gérant : le propriétaire l'a créé lui-même (Add user > Create new user, confirmé d'office) et a saisi seul le mot de passe. C'est le seul compte de la base.

**Mise en ligne :** demande de fusion n° 1, en fusion ordinaire (9eee616). J'ai vérifié que la page servie est identique, octet pour octet, à la version essayée. La connexion et Google Agenda ont été essayés en ligne par le propriétaire.

**Fermeture de la base** (soir), après un nouvel export du propriétaire (6 prestataires, 34 logements, 45 missions) :
- `fermer-la-base.sql`, avec l'identifiant du compte du gérant : succès.
- Essai de l'intrus, avec la seule clé publique : lecture, ajout et suppression renvoient HTTP 401 sur les trois tables.
- `verifier-la-fermeture.sql` :
  - visiteur anonyme : refusé ;
  - autre compte : 0 ligne vue, écriture refusée ;
  - gérant : 45 missions, ajout, modification, import et suppression acceptés ;
  - rien n'a été modifié.
- Contrôle final :
  - données : 6 / 34 / 45, aucune trace des essais ;
  - règles : trois « gerant seulement » ;
  - droits : authenticated limité à SELECT, INSERT, UPDATE et DELETE ; anon n'en a plus aucun.
- Application en ligne rechargée avec la session du gérant : elle affiche toutes les données.

**Retour en arrière :** `rouvrir-la-base.sql`, essayé sur la base d'essai.

**Base d'essai :** projet Supabase distinct « appli-menages-essai ». Il contient une copie anonymisée des données (aucun nom, e-mail, agenda ni code d'accès réel). Il est fermé et conservé pour les lots suivants.

**Reste à faire :**
- limiter EmailJS au domaine de l'application ;
- changer les codes des boîtes à clés, lisibles tant que la base était ouverte (décision du propriétaire) ;
- ajouter la tâche de réveil Supabase, absente du dépôt : faite au lot 2.

## 10 décembre 2026 : lot 2 (agenda Google fiable, trois e-mails, réveil de la base)

**Export préalable** du propriétaire : 6 prestataires, 34 logements, 45 missions, dont 44 avec un rendez-vous dans un agenda.

**État de la base relevé juste avant :** trois règles « gerant seulement », un seul compte, aucune fonction. Droits : authenticated limité à SELECT, INSERT, UPDATE et DELETE ; anon n'a aucun droit.

**Ajouts** (`lot-2-ajouts.sql`, avec l'identifiant du compte du gérant) : succès. Le texte entier passe en une transaction, garde-fou de fermeture compris.

**Vérification** (`lot-2-verifier.sql`, qui s'annule d'elle-même) :
- visiteur anonyme : liste à retirer refusée, table de réveil refusée, réveil accepté ;
- autre compte : 0 ligne vue, écriture refusée ;
- gérant : liste et nouvelles colonnes acceptées ;
- 44 missions avec rendez-vous, dont 44 avec leur agenda noté ;
- 0 mission à venir sans rendez-vous ; les 26 missions à venir sont à jour.

**Essai de l'extérieur**, avec la seule clé publique :
- `rpc/reveil` répond HTTP 200 ;
- la liste à retirer et la table de réveil répondent HTTP 401 ;
- lecture, ajout et suppression répondent HTTP 401 sur les trois tables.

**Mise en ligne :** demande de fusion n° 2, en fusion ordinaire (734238c), juste après les ajouts et sans modification de mission entre les deux. La page servie est identique, octet pour octet, à la version essayée. Rechargée avec la session du gérant, elle affiche les 45 missions, sans erreur ni bandeau.

**EmailJS :**
- Une copie des anciens réglages a été gardée.
- Nouveau modèle « Mission annulée ».
- Réponses des prestataires dirigées vers l'adresse contact de la conciergerie, sur les deux modèles.
- Nouveau texte du modèle principal : création et modification, avec « Ce qui change ».
- Le code d'accès n'est plus jamais envoyé par e-mail.

**Essai guidé en ligne**, avec un prestataire « Essai » dont l'agenda est celui du gérant :
- création : rendez-vous créé et e-mail envoyé ;
- modification : même rendez-vous déplacé, sans doublon, et e-mail « Mission modifiée » envoyé ;
- suppression : rendez-vous retiré, aucune note « à retirer » restante, et e-mail « Mission annulée » envoyé.

**Tâche de réveil** (`.github/workflows/reveil-supabase.yml`) : ajoutée par une demande de fusion à part, parce que l'envoi demandait un droit GitHub de plus (« workflow »).

**Retour en arrière :** `lot-2-annuler.sql`. Désactiver d'abord la tâche de réveil dans GitHub.

## 11 décembre 2026 : lot 2 bis (e-mails groupés en récapitulatifs, envoyés d'un clic)

**Principe :** les e-mails ne partent plus à chaque enregistrement.
- Un bandeau bleu compte les changements à annoncer.
- Un clic sur « Envoyer les récapitulatifs » envoie un seul e-mail par prestataire : nouvelles missions, missions modifiées (avec « Ce qui change ») et missions annulées.
- La nouvelle table `missions_connues` retient ce que chaque prestataire sait de ses missions.

**Relectures :** deux relectures indépendantes ont été faites, la seconde sur les corrections. Tous les défauts trouvés sont corrigés, puis contre-essayés sur la page d'essai et sur la base d'essai. Sur la base d'essai, le garde-fou a refusé un identifiant de gérant erroné.

**Export préalable** du propriétaire : 7 prestataires, 34 logements, 45 missions.

**État relevé juste avant :** quatre règles « gerant seulement », un seul compte, pas de table des récapitulatifs.

**Ajouts** (`lot-2b-ajouts.sql`, avec l'identifiant du compte du gérant) : succès, garde-fous compris.

**Vérification** (`lot-2b-verifier.sql`, qui s'annule d'elle-même) :
- visiteur anonyme : refusé ;
- autre compte : 0 ligne vue, écriture refusée ;
- gérant : ajout, modification et suppression acceptés ; il voit 26 lignes sur 26 ;
- 26 missions à venir avec prestataire, 26 déjà connues, 0 écart.

**Essai de l'extérieur** avec la seule clé publique : HTTP 401 en lecture, en ajout et en suppression sur la nouvelle table, et en lecture sur les missions et les prestataires.

**Mise en ligne :** demande de fusion n° 4, en fusion ordinaire (ea755a6). La page servie est identique, octet pour octet, à la version essayée. Avec la session du gérant, elle affiche 45 missions, aucune erreur et aucun changement en attente.

**EmailJS :**
- Le modèle « Mission annulée » (`template_k50njii`) porte désormais le récapitulatif : objet « 🧹 {{titre}} », contenu {{intro}} et {{contenu}}.
- Une copie de son ancien texte a été gardée, pour un retour en arrière.
- Le modèle principal du lot 2 (`template_k8lprcs`) n'a pas été touché.

**Essai guidé en ligne**, avec le prestataire « Essai » :
- Deux missions ont été créées depuis un onglet resté sur l'ancienne page : deux e-mails immédiats sont partis, au format du lot 2. GitHub Pages laisse les navigateurs garder la page 10 minutes : après une mise en ligne, il faut forcer le rechargement (Cmd + Maj + R) sur chaque appareil.
- Après rechargement, la nouvelle page comptait ces deux missions comme à annoncer. Un seul récapitulatif est parti (« 2 nouvelles missions ») et la base l'a noté.
- Suppression des deux missions, case cochée : rendez-vous retirés de l'agenda, puis un seul récapitulatif reçu (« 2 missions annulées »).
- État final : 45 missions, 26 connues, rien en attente.

**Retour en arrière :**
1. Remettre en ligne la page du lot 2.
2. Remettre dans EmailJS l'ancien texte du modèle « Mission annulée ».
3. Lancer `lot-2b-annuler.sql`.

**À suivre :**
- Restreindre EmailJS à l'adresse de l'application : le texte des e-mails est entièrement composé par la page.
- Changer les codes des boîtes à clés (décision du propriétaire).

## 11 décembre 2026 : EmailJS, puis lot 3 (nouveau look)

**EmailJS (suite du lot 2 bis) :**
- La restriction d'EmailJS aux adresses de l'application (Account › Security › Domains) est réservée aux abonnements payants. Elle n'a pas été faite.
- À la place, l'ancien modèle principal du lot 2 (`template_k8lprcs`) est neutralisé : son destinataire `{{email_prestataire}}` est remplacé par l'adresse de contact de la Conciergerie. Objet et contenu inchangés, vérifiés après rechargement. Ce modèle n'écrit donc plus qu'à la Conciergerie, même depuis une page restée sur une ancienne version.
- Le modèle des récapitulatifs (`template_k50njii`) n'est pas touché.
- **Retour au lot 2 :** remettre `{{email_prestataire}}` comme destinataire de `template_k8lprcs`.
- Codes des boîtes à clés : le propriétaire a décidé de ne pas les changer.

**Lot 3 : nouveau look.** Aucun changement de la base, de l'agenda ni des récapitulatifs ; pas d'export nécessaire.
- Couleurs et polices du site de la Conciergerie.
- En-tête réduit :
  - un bouton d'ajout selon l'onglet ;
  - un menu « ⋯ » pour Google Agenda, les sauvegardes et la déconnexion.
- Rubriques dans une barre en bas sur téléphone, en onglets sur ordinateur.
- Missions :
  - rangées par jour (« Aujourd'hui », « Demain »…) ;
  - la carte entière ouvre la fiche ; elle montre aussi le prix et les consignes (demande du propriétaire) ;
  - filtres par prestataire et par logement.
- Missions passées, rangées automatiquement selon la date, sans rien écrire dans la base (choix du propriétaire) :
  - celles des 3 derniers jours restent en haut de la liste, en une ligne chacune ;
  - les plus anciennes vont dans « Archives », en bas de la liste, où on les retrouve 20 par 20.
- Fiche mission en trois blocs, avec la recherche du logement.
- Le statut se choisit dans la fiche.
- La suppression se fait en bas de fiche, avec la même confirmation qu'avant.
- Logements triés, avec une recherche.
- Boutons d'au moins 44 px.

**Relecture indépendante :** rien de bloquant. Deux points importants, corrigés :
- Changer seulement le statut relançait tout l'enregistrement et la mise à jour de l'agenda. Désormais, comme avant le lot 3, seul le statut est écrit : ni agenda, ni récapitulatif.
- Une mission dont le prestataire ou le logement a été supprimé était rattachée en silence au premier de la liste. La fiche affiche maintenant « — À choisir — », et l'enregistrement demande de choisir.

Six points mineurs, corrigés aussi :
- vider la recherche de logement remet le logement d'origine ;
- focus clavier gardé ;
- le message en haut d'écran laisse passer les touchers ;
- bords d'écran des iPhone à encoche ;
- un statut inconnu venu d'un import est gardé ;
- le menu « ⋯ » se ferme au toucher, et « Importer » est accessible au clavier.

**Seconde relecture**, sur les corrections : elles sont justes, rien de bloquant. Trois défauts mineurs relevés, corrigés et contre-essayés :
- une mission dont le prestataire ou le logement a disparu peut quand même changer de statut seule ;
- le menu se ferme aussi au clavier ;
- le focus revient sur la carte redessinée.

« Importer » garde l'étiquette d'origine, sûre sur iPhone.

**Essais** sur la page d'essai (fausse base) : 79 vérifications automatiques réussies.
- Création, modification annoncée ou tue, statut seul, statut avec un autre champ, changement de prestataire, suppression depuis la fiche, envois groupés.
- Prix et consignes sur les cartes, derniers jours, archives, filtres, recherches, logement ou prestataire disparu, statut inconnu, menu, touche Échap, focus.
- Aucun piège d'injection déclenché.
- Parcours refaits à la main par les boutons : nouvelle mission, modification, confirmation de suppression.

**Mise en ligne :** demande de fusion n° 6, en fusion ordinaire, avec l'accord du propriétaire. La vérification de la page servie sera notée avec le lot suivant.

**Retour en arrière :** remettre en ligne la page du lot 2 bis (`conciergerie.html` de 622b157). Rien à faire dans la base ni dans EmailJS.

**Vérification du lot 3 en ligne :** le 11 décembre vers 7 h 15, la page servie par GitHub Pages est bien celle de la fusion n° 6. Contrôle en lecture seule avec la session du gérant : missions, prestataires et logements chargés, prochaines missions en cartes, « Archives » en bas, aucune erreur.

## 11 décembre 2026 : planning de la semaine

Validé par le propriétaire sur maquette, puis codé. Aucun changement dans la base ni dans EmailJS : c'est un autre affichage des mêmes missions.

**Ce qui change dans l'onglet Missions :**
- Un bouton « Liste | Semaine ». La liste reste l'affichage par défaut ; le choix est retenu sur chaque appareil.
- Flèches ‹ › pour changer de semaine, et « Revenir à cette semaine ».
- Pastilles par prestataire avec le nombre de ménages de la semaine ; toucher un prénom ne montre que ses ménages (même filtre que la liste).
- Une phrase résume la semaine : le nombre de ménages et la journée la plus chargée.
- Sur téléphone, les 7 jours l'un sous l'autre, avec l'heure, le logement et le prestataire ; aujourd'hui est encadré, les jours passés sont grisés, une coche marque les ménages terminés.
- Sur ordinateur, un tableau : une ligne par prestataire, une colonne par jour, un total par jour.
- Toucher un ménage ouvre sa fiche.
- Une mission dont le prestataire a disparu apparaît sous « Sans prestataire ».

**Relecture indépendante :** rien de grave. Cinq défauts mineurs, corrigés et contre-essayés :
- le point de couleur des prestataires était déformé dans le tableau ;
- un nom de prestataire très long écrasait le nom du logement sur téléphone ;
- « Sans prestataire » perdait sa couleur d'alerte ;
- dans le tableau, un lecteur d'écran n'entendait ni le jour ni le prestataire ;
- le focus clavier se perdait quand une mission part dans une autre semaine.

Les essais ont montré un sixième point, corrigé aussi : le focus se perdait quand l'agenda redessine le planning après un enregistrement.

**Essais** sur la page d'essai (fausse base) : 66 vérifications automatiques du planning réussies, et les 79 du lot 3 rejouées sans échec.
- Semaine en cours, suivante, précédente, à cheval sur deux mois et deux années, « 1er ».
- Tri par heure, mission sans heure, sans date, sans prestataire ou sans logement.
- Filtre, comptes, total, fiche ouverte puis fermée, focus clavier, enregistrement depuis le planning.
- Aucun piège d'injection déclenché.

**Retour en arrière :** remettre en ligne la page du lot 3 (`conciergerie.html` de 38cb206). Rien à faire dans la base ni dans EmailJS.
