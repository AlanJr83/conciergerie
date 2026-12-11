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
