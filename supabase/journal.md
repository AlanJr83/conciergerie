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

**Vérification du planning en ligne :** le 11 décembre vers 7 h 45, la page servie par GitHub Pages est bien celle de la fusion n° 7. Contrôle en lecture seule avec la session du gérant : 45 missions, 7 prestataires, 34 logements ; la semaine du 7 au 13 décembre montre le ménage prévu ; aucune erreur.

## 11 décembre 2026 : récapitulatif financier (lot 4, points 1 à 4)

Validé par le propriétaire sur maquette, puis codé. Aucun changement dans la base, dans EmailJS ni dans l'agenda : le prix reste un texte dans la colonne `cout`. Le suivi « payé » (point 5) est remis à plus tard, car il demande une colonne de plus.

Avant le codage, lecture seule des vraies données : les 45 prix sont des montants simples (un seul écrit « 70€ »), tous les statuts sont « À venir », aucun ménage orphelin.

**Ce qui change dans l'onglet Récapitulatif :**
- Flèches ‹ › pour changer de mois, du premier au dernier mois qui a des ménages, mois en cours compris, et « Revenir au mois en cours ». Les mois à venir sont accessibles (janvier 2027 était invisible). Plus de calcul de date en heure universelle.
- Les totaux sont calculés en centimes. Un prix qui n'est pas un montant n'est plus compté au hasard : il est signalé « à vérifier », hors total, dans un encadré qui ouvre la fiche. Un prix vide est signalé « sans prix ».
- « Fait » et « À venir » d'après la date : un jour passé est fait ; aujourd'hui et après, à venir. Le statut n'entre pas en compte.
- Un ménage dont le prestataire a disparu est compté sous « Sans prestataire » : le total du mois est toujours la somme des cartes.
- Totaux par prestataire (cartes dépliables sur téléphone) et par logement. Sur ordinateur, deux tableaux et le détail des ménages.
- Bouton « Exporter le mois pour un tableur » : un fichier `menages-AAAA-MM.csv` (point-virgule, UTF-8, virgule décimale) avec date, jour, logement, prestataire, état, prix et remarque, puis le total. Ni adresse, ni code d'accès, ni e-mail. Un texte qui commencerait par = + - @, une tabulation ou un retour est neutralisé.

**Ce qui change dans la fiche mission :**
- Le champ devient « Prix du ménage », avec un clavier numérique et le signe €. Il n'accepte qu'un montant (75, 75,50, 75 €, 1 200) ou rien. Sinon : « Indiquez un montant en euros, par exemple 60. Le détail du calcul peut aller dans les consignes. »
- Un simple changement de statut reste possible sans corriger le prix.
- Le prix est enregistré sous la forme « 75 » ou « 75,50 ». S'il donne le même montant que l'ancien (« 70 » au lieu de « 70€ »), l'ancien texte est gardé : aucun faux changement n'est annoncé au prestataire.
- Les cartes affichent « 110 € » au lieu de « 110 ».

Les e-mails et la description des rendez-vous de l'agenda ne changent pas.

**Relecture indépendante :** rien de bloquant ; totaux, centimes, mois, protection contre l'injection et fichier pour tableur jugés justes. Quatre défauts mineurs, corrigés et contre-essayés :
- un prix modifié puis remis à sa valeur déjà annoncée (« 70€ » → « 75 » → « 70 ») aurait annoncé un faux changement « 70€ → 70 » : le texte déjà annoncé au prestataire est maintenant repris ;
- un changement de statut avec le même montant retapé autrement réécrivait toute la mission : seul le statut est écrit ;
- « 1 200 » avec une espace fine, et « 75, », étaient refusés : acceptés ;
- l'encadré disait « Touchez » aussi sur ordinateur (« Cliquez dessus ») ; un groupe dont aucun ménage n'a de prix affiche « sans prix ».

Remarque gardée pour plus tard : les e-mails et l'agenda montrent le prix tel qu'il est enregistré, sans le signe € (« 60 »), comme c'est déjà le cas pour presque tous les prix actuels.

**Essais** sur la page d'essai (fausse base) : 98 vérifications automatiques du récapitulatif réussies, et les 79 du lot 3 et 66 du planning rejouées sans échec.
- Lecture des prix, arrondis, séparateurs de milliers, textes refusés.
- Mois suivant et précédent, changement d'année, fin de mois (31 mars → février), mois hors limites, « Revenir au mois en cours ».
- Fait et à venir selon la date, aujourd'hui compté à venir, barre d'avancement.
- Total égal à la somme des cartes, ménage sans prestataire, logement au seul prix douteux.
- Fichier pour tableur : en-tête, lignes, total, BOM, fins de ligne, aucune adresse ni code, formules neutralisées.
- Fiche : prix refusé sans rien écrire, message, focus, statut seul, même montant gardé sans annonce, nouveau montant annoncé, prix vide.
- Focus clavier gardé à chaque nouveau dessin ; aucun piège d'injection déclenché ; affichage vérifié à 320, 390, 800 et 1280 pixels de large.
- Deux essais du lot 3 adaptés à la nouvelle règle : la carte affiche « 75 € » ; la fiche au prix piégé n'enregistre plus qu'un changement de statut.

**Retour en arrière :** remettre en ligne la page du planning (`conciergerie.html` de 4eb3251). Rien à faire dans la base ni dans EmailJS. Les prix enregistrés entre-temps (« 75 » ou « 75,50 ») restent lisibles par l'ancienne page.

**Vérification en ligne du lot 4** (demande de fusion n° 8) : la page publiée est bien la nouvelle (empreinte d75646e2…). Lecture seule avec la session du propriétaire : 45 missions, 7 prestataires, 34 logements, aucun prix douteux. Les totaux des mois d'octobre 2026 à janvier 2027 sont égaux à un calcul indépendant et à la somme des cartes. Aucune erreur dans la console.

## 11 décembre 2026 : ajouts rapides de ménages

Validé par le propriétaire sur maquette, puis codé. Aucun changement dans la base, dans EmailJS ni dans l'agenda.

Avant le codage, lecture seule des vraies données : sur les 13 logements qui ont plusieurs ménages, 12 ont toujours le même prix et 10 toujours le même prestataire. Les heures varient peu (10:30 et 10:00 le plus souvent), les consignes changent à chaque fois.

**Fiche d'une nouvelle mission, pré-remplie selon le logement :**
- Le logement passe avant le prestataire (« Logement et prestataire »). Les deux commencent sur « — À choisir — » : plus de premier prestataire choisi par défaut sans qu'on le voie.
- Dès qu'un logement est choisi (dans la liste, ou par la recherche qui propose le premier trouvé), la fiche reprend son dernier ménage : prestataire, heure de début, heure de départ et prix. Chaque champ repris porte l'étiquette « repris », et un encadré dit d'où viennent les valeurs.
- Jamais repris : la date, l'arrivée des prochains locataires, les consignes. Un bouton propose de reprendre les dernières consignes d'une touche, seulement si la case est vide.
- Ce qui a été rempli à la main n'est jamais écrasé. Ce qui a été repris suit le logement si on en change, et revient à vide (ou 09:00 pour l'heure) pour un logement sans historique : « Premier ménage pour ce logement : rien à reprendre ».
- Un prix qui n'est pas un simple montant n'est pas repris.
- Si le prestataire choisi n'est pas celui du dernier ménage du logement, l'encadré le dit, avec un bouton « Mettre … ».

**Bouton « Créer et en ajouter un autre » :**
- Il crée la mission exactement comme « Créer la mission » : agenda mis à jour, annonce dans le prochain récapitulatif selon la case « Prévenir ».
- Aussitôt la mission enregistrée, une fiche vide s'ouvre. Elle garde la date et le prestataire (étiquettes « gardée », « gardé ») et l'état de la case « Prévenir ». Un bandeau confirme la mission créée, et une ligne compte les ménages du jour (« 2e ménage du samedi 19 décembre »).
- Le bouton « Annuler » devient « Fermer ».
- L'agenda de la mission précédente se met à jour pendant ce temps ; son résultat s'écrit dans le bandeau de la fiche suivante.
- Les deux boutons de création sont grisés ensemble pendant l'enregistrement : pas de double création.

La fiche d'une mission existante ne change pas, sauf l'ordre « Logement » puis « Prestataire ».

**Relecture indépendante :** rien de bloquant : pas de mission en double ni perdue, pas d'injection, agenda et e-mails identiques à une création ordinaire. Un point à corriger et quatre détails, corrigés et contre-essayés :
- pendant un ajout en série, le message de fin de la mission précédente (agenda à jour) arrivait après coup et pouvait cacher une alerte sur la suivante (par exemple un enregistrement refusé). Le résultat s'écrit désormais dans le bandeau « Mission créée » de la fiche suivante ; s'il faut un message, il nomme la mission (« Villa …, samedi 19 : … ») et ne remplace jamais une alerte affichée ;
- dans la fiche d'une mission existante dont le logement a disparu, la recherche choisissait le premier logement trouvé : elle garde « À choisir », comme avant ;
- après « Mettre … », changer encore de logement pouvait remplacer le prestataire : ce choix compte maintenant comme fait à la main, et un prestataire gardé retrouve son étiquette ;
- l'encadré de reprise n'est plus lu à chaque lettre tapée ; le bandeau « Mission créée » est annoncé par les lecteurs d'écran ;
- la fiche est figée pendant l'enregistrement, pour que rien de tapé à ce moment ne se perde.

**Essais** sur la page d'essai (fausse base) : 78 vérifications automatiques des ajouts rapides réussies.
- Fiche neuve : logement et prestataire « À choisir », rien de repris ; reprise du prestataire, des heures et du prix ; date, arrivée et consignes jamais reprises ; prix illisible non repris ; logement sans historique ; changement de logement ; recherche.
- Rien de ce qui a été rempli à la main n'est écrasé ; bouton des consignes ; « Mettre … ».
- Série : mission créée, fiche rouverte avec date, prestataire et case « Prévenir » gardés, compteur du jour, « Fermer », Échap, focus ; logement manquant refusé ; double clic sans doublon ; agenda mis à jour pour chaque mission ; case « Prévenir » respectée.
- Agenda lent : résultat dans le bandeau, sans cacher l'alerte affichée ; agenda en échec : bandeau en alerte et message nommé.
- Fiche d'une mission existante inchangée ; aucun piège d'injection déclenché.
- Les 79 vérifications du lot 3, les 66 du planning et les 98 du récapitulatif rejouées sans échec. Un essai du lot 3 adapté : la liste des logements d'une nouvelle fiche commence par « — À choisir — ».
- Affichage vérifié à 320, 390 et 1280 pixels de large, sans débordement.

**Retour en arrière :** remettre en ligne la page du planning (`conciergerie.html` de 935afef). Rien à faire dans la base ni dans EmailJS.

**Mise en ligne :** demande de fusion n° 9, en fusion ordinaire (32faf1f), avec l'accord du propriétaire. La page servie est identique, octet pour octet, à la version essayée (empreinte 3a766eea…). Vérifiée en ligne avec la session du gérant, sans rien enregistrer : la fiche se pré-remplit correctement pour les 6 logements essayés.

## 11 décembre 2026 : lot 5, Rivage Opérations (linge et frais)

Validé par le propriétaire sur maquette (« Oui, code-la »), puis codé sur la branche `claude/operations`.

**Nom et barre du bas :**
- L'appli s'appelle « Rivage Opérations » (onglet du navigateur, écran de connexion, en-tête).
- Barre du bas : Missions · Linge · Frais · Récap. Prestataires et Logements s'ouvrent depuis le menu « ⋯ ».
- Les bandeaux des ménages (récapitulatifs à envoyer, agendas) restent dans Missions, Récap, Prestataires et Logements ; ils ne s'affichent pas dans Linge et Frais.

**Linge (gérant) :**
- Trois compteurs : au local, chez le partenaire, en retard. Les lots en cours, les retards d'abord et en rouge ; les lots rapportés ces 30 derniers jours, repliés.
- Total du mois (sacs et euros), pour comparer avec la facture du partenaire.
- Fiche « Linge à traiter » : logements des ménages d'hier et d'aujourd'hui en un clic, ou recherche ; nombre de sacs de 10 kg (− et +, de 1 à 99) ; prix par sac (30 € par défaut, modifiable) et total ; date de dépôt (aujourd'hui) ; date de retour proposée : veille de l'arrivée des prochains locataires notée dans le ménage du logement le plus proche du dépôt (3 jours au plus), jamais avant le dépôt, sinon vide ; note pour le partenaire ; « Enregistrer et en ajouter un autre ».
- Fiche d'un lot existant : étape (au local, récupéré, rapporté au local, remis en main propre) et suppression.
- Bouton « Couper l'accès » / « Rétablir l'accès » du partenaire.

**Partenaire blanchisserie :**
- Un compte à part, invité par le gérant. Il ne voit qu'un écran « Blanchisserie » : « À récupérer au local » (bouton « J'ai récupéré les sacs ») et « À rapporter » (« Rapporté au local » ou « Remis à … »), avec annulation d'une erreur de doigt pendant 2 jours, et le nombre de sacs du mois.
- Ni prix, ni adresse, ni code, ni frais : la base ne lui donne que le nom du logement recopié sur le lot. Il n'a aucune règle d'accès aux tables ; il passe par deux fonctions de la base qui vérifient son accès à chaque appel.
- Accès coupé : écran « Votre accès est suspendu », plus rien de lisible ni de modifiable.
- Le lien d'invitation ouvre « Bienvenue ! Choisissez votre mot de passe », puis l'écran Blanchisserie.

**Frais :**
- Trois gros boutons : Passage, Achat, Sous-traitance. Mois par mois, « À refacturer » ou « Tout le mois », total à refacturer, regroupé par logement, bouton « Marquer refacturé » (avec confirmation, annulable depuis la fiche du frais). Les frais d'autres mois encore à refacturer sont signalés.
- Fiches : type modifiable ; logements récents en un clic ; date (aujourd'hui) ; montant (vide par défaut, aucun tarif de passage n'ayant été donné) ; achat : article et lieu ; sous-traitance : métier (Plombier, Électricien, Électroménager, Serrurier, Chauffagiste, Autre), artisan et motif ; passage : motif ; lieux et artisans déjà utilisés proposés ; case « À refacturer au propriétaire » cochée par défaut ; « Enregistrer et en ajouter un autre » (garde le type, le logement et la date).
- Fichier du mois pour un tableur (une ligne par frais, total, dont à refacturer), formules neutralisées.

**Sauvegardes :** l'export contient aussi les frais et le linge (seulement s'ils ont pu être lus, sinon un avertissement qui dit lequel manque) ; l'import les restaure, sans défaire une refacturation ni une étape plus avancée déjà notée dans la base. L'accès du partenaire n'est pas dans la sauvegarde : après une remise à zéro de la base, l'inviter de nouveau.

**Base (fichiers `lot-5-*.sql`) :** uniquement des ajouts : tables `frais`, `linge`, `acces`, une règle « gerant seulement » sur chacune, trois fonctions (`mon_role`, `linge_partenaire`, `linge_noter`) interdites aux anonymes, et un garde-fou final qui annule tout si la base n'est pas restée fermée. L'identifiant du gérant est relu dans la règle des missions. Si ces ajouts manquent, la page marche comme avant pour le gérant ; seuls Linge et Frais affichent « Cet onglet n'a pas pu être chargé ».

**Essais sur la base d'essai** (projet « appli-menages-essai », jamais la vraie base) :
- `lot-5-ajouts.sql` passé, garde-fou compris ; `lot-5-essai-acces.sql` : 40 vérifications de droits sur 40 (partenaire, partenaire coupé, compte inconnu, gérant, anonyme), tout annulé ensuite ; tables et fonctions refusées à un visiteur anonyme (HTTP 401) ; `lot-5-verifier.sql` : « oui » partout.
- `lot-5-annuler.sql` passé : tables et fonctions retirées, les cinq anciennes règles intactes. Puis, après les corrections de la relecture : ajouts remis, vérification (« oui » partout, contrôle de l'anonyme renforcé), droits 40 sur 40, annulation (version finale), ajouts remis une dernière fois.

**Relecture indépendante :** aucune fuite de données, aucune injection, droits de la base et calculs d'argent justes. Un point important et dix détails, corrigés et contre-essayés :
- important : une page du gérant restée ouverte longtemps pouvait, en enregistrant un lot (un sac de plus, une note), remettre « au local » un lot que le partenaire venait de récupérer. Désormais l'étape n'est envoyée que si on l'a changée dans la fiche, et seulement si le lot en est toujours là où on l'a vu ; sinon rien n'est enregistré, la fiche montre l'étape actuelle et garde le reste. Linge et Frais se relisent aussi quand on y revient ou qu'on rouvre l'appli (au plus une fois par minute) ;
- de même, réenregistrer un frais ne défait plus une refacturation notée sur un autre appareil, et « Marquer refacturé » ne touche qu'aux frais pas encore marqués (et le dit) ;
- les lots d'un mois passé se déplient sous le total du mois (« Voir les lots du mois ») : on peut les corriger au moment de la facture ;
- « + Linge » et les fiches ne s'ouvrent plus si le linge ou les frais n'ont pas pu être chargés ;
- un logement renommé : le nom suit sur les lots de linge, que voit le partenaire ;
- « Remettre à refacturer » ne perd plus ce qui a été modifié dans la fiche ; date de retour proposée juste au changement d'heure ; message de sauvegarde précis ; `lot-5-verifier.sql` plus strict ; `lot-5-annuler.sql` rappelle de supprimer le compte du partenaire.
- Laissé tel quel : sur une base sans les ajouts du lot 5, tout compte connecté est pris pour le gérant ; les règles de la base ne lui montrent rien de plus (le compte du partenaire n'existera qu'après les ajouts).

**Essais** sur la page d'essai (fausse base) : 135 vérifications du lot 5 et 60 des corrections (lot périmé, conflit d'étape, lot supprimé entre-temps, panne, relectures, refacturations sur deux appareils, lots du mois, import d'une sauvegarde plus ancienne, logement renommé, changement d'heure), plus les 79 du lot 3, 66 du planning, 98 du récapitulatif et 78 des ajouts rapides : 516 vérifications, aucun échec, aucun piège d'injection déclenché. Affichage vérifié à 320, 390 et 1280 pixels de large, sans débordement, écran du partenaire compris.

**Retour en arrière :** remettre en ligne la page des ajouts rapides (`conciergerie.html` de 32faf1f), puis exécuter `lot-5-annuler.sql` (après un export si des frais ou du linge ont été saisis). Rien à faire dans EmailJS ni dans l'agenda.

**Vraie base, 11 décembre vers 10 h 45 :** avec l'accord du propriétaire et après son export (7 prestataires, 34 logements, 45 missions), `lot-5-ajouts.sql` exécuté (texte identique au fichier essayé, garde-fou passé). `lot-5-verifier.sql` : « oui » partout ; aucun partenaire, aucun frais, aucun lot. Relevé avant et après, en lecture seule : mêmes nombres et mêmes empreintes pour les prestataires, les logements, les missions et les envois connus, donc aucune donnée existante modifiée. Un visiteur anonyme est refusé sur les trois nouvelles tables et les trois fonctions (HTTP 401). La page en ligne n'utilise pas encore ces tables.

**Mise en ligne :** demande de fusion n° 10, en fusion ordinaire (b34ffb0), avec l'accord du propriétaire. La page servie est identique, octet pour octet, à la version essayée (empreinte be748097…). Ouverte avec la session du gérant, sans rien enregistrer : reconnue comme gérant par la base, barre Missions · Linge · Frais · Récap, Linge et Frais chargés (vides), 7 prestataires, 34 logements et 45 missions, aucune erreur. Reste à faire, quand le propriétaire le voudra : inviter le partenaire blanchisserie et lui ouvrir l'accès.

## 11 décembre 2026 : logo de la conciergerie, icône d'application, onglet Linge

**Demande du propriétaire :** un lit au lieu du t-shirt sur l'onglet Linge ; le logo de la conciergerie dans l'appli et comme icône, pour la mettre en raccourci sur l'iPhone.

**Fait (page seulement, rien dans la base) :**
- onglet Linge : un lit dessiné au trait, du même style que les trois autres icônes de la barre du bas ;
- écran de connexion : le logo horizontal du site remplace la ligne « Conciergerie du Rivage » ;
- en-tête : la pastille ronde du logo à gauche du titre. Elle se masque sur les écrans de moins de 360 pixels de large, et sur téléphone dans Prestataires et Logements, dont les titres longs se couperaient sinon ;
- trois images à côté de la page, reprises du thème du site : `logo-pastille.png` (192 pixels, aussi l'icône de l'onglet du navigateur), `logo-rivage.png` (520 pixels), et `apple-touch-icon.png` (180 pixels, la pastille sur fond blanc, sans transparence, pour l'écran d'accueil de l'iPhone). Nom sous l'icône : « Rivage ».

**Essais :** syntaxe vérifiée, aucun caractère invisible. Titres entiers et pas de débordement à 320, 375, 390 et 768 pixels, sur les six écrans du gérant et sur l'écran du partenaire. Les six séries d'essais repassent : 135, 60, 79, 66, 98 et 78, soit 516 sur 516.

**Stockage relevé dans Supabase, en lecture seule :** base de 27 Mo sur les 500 Mo de l'offre gratuite, dont 328 ko pour les huit tables de l'appli ; le reste appartient à Supabase. L'offre gratuite ne fait aucune sauvegarde de la base : les seules sauvegardes sont les exports JSON du propriétaire.

**Retour en arrière :** remettre en ligne `conciergerie.html` de b34ffb0 ; les trois images peuvent rester.

**Mise en ligne :** demande de fusion n° 11, en fusion ordinaire (be10489), avec l'accord du propriétaire ; elle contient aussi la note du journal sur la mise en ligne du lot 5. La page servie est identique, octet pour octet, à la version essayée (empreinte e0410af1…), et les trois images aussi. Ouverte avec la session du gérant, sans rien enregistrer : logo et pastille chargés, lit sur l'onglet Linge, icônes déclarées, 7 prestataires, 34 logements et 45 missions, aucune erreur, pas de débordement à 390 pixels.

## 11 décembre 2026 : 16 couleurs de prestataires

**Demande du propriétaire :** plus de couleurs, pour que chaque prestataire ait la sienne. Il y en avait 6 pour 7 prestataires, et deux partageaient le bleu.

**Fait (page seulement, rien dans la base) :**
- 16 couleurs, chacune avec un nom : les 6 d'origine d'abord, dans le même ordre, donc personne ne change de couleur. Les 10 nouvelles : vert sapin, bleu marine, turquoise, jaune, marron, gris, vert pomme, bordeaux, violet et fuchsia. Elles ont été choisies pour se distinguer, même en petit point ; la paire la plus proche reste bleu et lavande, déjà là avant ;
- nouveau prestataire : l'appli coche d'office la première couleur que personne n'a. Si les 16 sont prises, elle coche la moins utilisée ;
- dans la fiche, les couleurs déjà prises par un autre prestataire sont pâles, avec une phrase qui l'explique. Elles restent choisissables, et la couleur cochée reste toujours vive ;
- chaque pastille porte le nom de sa couleur, et le nom du ou des prestataires qui l'ont déjà (lecteur d'écran, et bulle au survol sur ordinateur).

**Essais :** syntaxe vérifiée, aucun caractère invisible. Nouvelle série `essais-couleurs.js` : 33 sur 33 (palette, couleur libre cochée, couleurs prises, enregistrement, modification, couleur partagée, 16 prises, aucun prestataire, aucun code injecté par un nom). Les six autres séries repassent : 135, 60, 79, 66, 98 et 78. Total : 549 sur 549. Pas de débordement à 320 pixels.

**Retour en arrière :** remettre en ligne `conciergerie.html` de be10489. Les couleurs déjà choisies restent valables, car la page accepte toute couleur.

**Mise en ligne :** demande de fusion n° 12, en fusion ordinaire (8239fe2), avec l'accord du propriétaire ; elle contient aussi la note du journal sur la mise en ligne du logo. La page servie est identique, octet pour octet, à la version essayée (empreinte 19f89db2…). Ouverte avec la session du gérant, sans rien enregistrer : 16 couleurs, et une fiche « nouveau prestataire » ouverte puis fermée, avec une couleur libre cochée (vert sapin) et les couleurs prises en pâle. Aucune erreur. Six prestataires à ce moment, chacun avec sa propre couleur.

## 11 décembre 2026 : mise à jour automatique de l'appli

**Pourquoi :** après la mise en ligne des couleurs, le raccourci de l'iPhone montrait encore l'ancienne page. GitHub laisse le téléphone garder la page 10 minutes, et le raccourci n'a pas de bouton « Recharger ».

**Fait (page seulement, rien dans la base) :**
- l'appli lit la date de la page en ligne (requête légère, sans copie gardée) et la compare à la date de la page affichée ;
- à l'ouverture, si une version plus récente existe, elle se recharge d'elle-même. Une seule tentative par version, pour ne jamais boucler ;
- au retour sur l'appli (au plus une vérification par minute), elle affiche plutôt un bandeau « Nouvelle version de l'appli » avec un bouton « Mettre à jour ». Sur l'écran de connexion, si rien n'est tapé, elle se recharge directement ;
- jamais de rechargement automatique avec une fiche ouverte, un enregistrement, un envoi d'e-mails ou une mise à jour des agendas en cours, ni depuis un lien d'invitation ou de mot de passe. Le bouton attend aussi la fin d'un enregistrement ;
- pour recharger, l'appli remplace la copie gardée puis ouvre la page avec un paramètre `maj`, qu'elle retire aussitôt de l'adresse ;
- pas de réseau, date absente ou page introuvable : rien ne se passe, sans message.

**Essais :** syntaxe vérifiée, aucun caractère invisible. Nouvelle série `essais-maj.js` : 30 sur 30. Les sept autres séries repassent : couleurs 33, puis 135, 60, 79, 66, 98 et 78, soit 579 sur 579. De bout en bout sur la page d'essai, avec une nouvelle version simulée : le bandeau apparaît, le bouton recharge la page à jour, l'adresse est nettoyée ; à l'ouverture, le rechargement se fait seul, une fois. Sur le vrai site, la date de la page et celle lue en ligne sont identiques : aucune fausse alerte.

**Limite :** les téléphones qui ont encore l'ancienne page en copie ne profitent de ce mécanisme qu'après l'avoir chargé une fois, donc au plus 10 minutes après cette mise en ligne.

**Retour en arrière :** remettre en ligne `conciergerie.html` de 8239fe2.

**Mise en ligne :** demande de fusion n° 13, en fusion ordinaire (04d467f), avec l'accord du propriétaire ; elle contient aussi la note du journal sur la mise en ligne des couleurs. La page servie est identique, octet pour octet, à la version essayée (empreinte 88a07c61…). Ouverte avec la session du gérant, sans rien enregistrer : la vérification tourne, la date de la page est la même qu'en ligne, donc ni rechargement ni bandeau ; 16 couleurs, données chargées, aucune erreur.

## 16 décembre 2026 : plannings en PDF pour les prestataires

**Demande du propriétaire :** un bouton pour créer, pour chaque prestataire, un PDF de ses ménages prévus, à lui envoyer en rappel de temps en temps, en plus de son agenda.

**Fait (page seulement, rien dans la base) :**
- menu « ⋯ » → « Plannings en PDF » (gérant seulement). La fenêtre propose trois périodes : 2 semaines, 4 semaines ou tout à venir. Elle liste chaque prestataire avec son nombre de ménages prévus, et un bouton « Créer le PDF » ;
- ménages retenus : ceux du prestataire, à partir d'aujourd'hui (date locale), jusqu'à la fin de la période comprise. Les ménages marqués terminés sont exclus. Tri par date, puis heure, puis logement ;
- le PDF (A4) reprend les informations des e-mails déjà envoyés aux prestataires : date, logement, heure de début, départ des voyageurs, arrivée des prochains voyageurs, coût et consignes. Il n'y a ni adresse, ni code d'accès, ni notes du logement. Il a le logo en tête, un bloc par ménage (jamais coupé entre deux pages), le jour rappelé en haut d'une nouvelle page, et la mention « Page x sur n » ;
- sur iPhone (écran tactile), le PDF s'ouvre dans la fenêtre « Partager » (WhatsApp, Mail, Messages…). Sur ordinateur, il se télécharge. Rien n'est envoyé tout seul ;
- l'outil PDF (jsPDF 4.2.1, licence MIT) n'est chargé qu'à l'ouverture de la fenêtre, depuis jsDelivr, avec son empreinte SRI. Si le chargement échoue, un message et un bouton « Réessayer » apparaissent ;
- les polices standard du PDF n'ont que les caractères « Windows-1252 » : les émojis et les symboles rares des consignes sont retirés, et les accents, €, œ et guillemets sont gardés. Des consignes trop longues pour une page sont raccourcies, avec un avertissement.

**Relecture indépendante (second assistant, sans le contexte) :** rien de grave. Ont été vérifiés : pas de fuite d'adresse ni de code, pas d'injection par un nom, empreinte SRI exacte, aucune écriture, PDF fabriqué avant l'ouverture du partage. Neuf remarques, toutes corrigées :
- jour rappelé après un saut de page ;
- chargement qui pouvait rester bloqué si le script arrivait vide ;
- faux message d'échec à la réouverture ;
- bloc plus haut qu'une page ;
- message d'état lu par VoiceOver ;
- partage refusé par le téléphone : « touchez à nouveau » au lieu d'un téléchargement douteux ;
- accents décomposés ;
- nom de fichier ;
- formulations : « le 16 décembre » pour un seul jour, prix lisible avec €, heure en texte libre, « Tout à venir ».

**Essais :**
- Syntaxe vérifiée, aucun caractère invisible ajouté.
- Le dossier temporaire de la page d'essai avait été vidé par le Mac. Il a été reconstruit à partir de l'historique de la conversation, et les huit séries existantes repassent sur la version en ligne (579 sur 579).
- Nouvelle série `essais-planning.js` : 94 sur 94. Elle couvre :
  - le menu, les périodes et les comptes ;
  - le contenu du PDF, avec l'absence d'adresse, de code et de notes ;
  - les sauts de page, la marge du bas, et le nettoyage des textes ;
  - le téléchargement sur ordinateur et le partage sur téléphone (réussi, annulé, refusé) ;
  - l'échec de chargement puis « Réessayer », et le focus ;
  - l'absence d'écriture et d'e-mail.
- Les huit autres séries repassent sur la nouvelle version : 79, 66, 98, 78, 135, 60, 33 et 30, soit 673 sur 673.
- Pas de débordement à 320 et 390 pixels. PDF d'exemple relu en image.

**Retour en arrière :** remettre en ligne `conciergerie.html` de 04d467f.

**Mise en ligne :** demande de fusion n° 14, en fusion ordinaire (fb3d151), avec l'accord du propriétaire ; elle contient aussi la note du journal sur la mise à jour automatique. La page servie est identique, octet pour octet, à la version essayée (empreinte 3fce75e6…). Vérifié sur la page en ligne, sans session et sans rien enregistrer : l'outil PDF se charge depuis jsDelivr avec son empreinte SRI, le logo est converti, un PDF d'essai aux noms fictifs se fabrique (« 75 € » bien écrit, nom de fichier correct), aucune erreur dans la console. Puis avec la session du propriétaire, connecté par lui-même dans le navigateur, sans rien enregistrer : la fenêtre s'ouvre par le menu, l'outil PDF est prêt, et les comptes de chaque prestataire, sur 2 semaines, 4 semaines et tout à venir, sont identiques à un recompte fait directement sur les missions. Un PDF a été fabriqué en mémoire pour chaque prestataire qui a des ménages, sans téléchargement : nom du prestataire et des logements présents, aucune adresse, aucun code, aucune note, ni e-mail ni agenda, rien de raccourci, 1 ou 2 pages. Aucun caractère des consignes n'est perdu. Depuis l'ouverture de la fenêtre, l'appli n'a fait aucune requête vers la base.
