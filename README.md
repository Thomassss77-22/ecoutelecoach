# Écoute le Coach

Application d'entraînement pour le cyclisme sur route (courses de 90 à 130 km), avec course à pied et musculation en complément.

**Ouvrir l'application :** https://thomassss77-22.github.io/ecoutelecoach/

## Ce qu'elle fait

- Plan de saison calculé à rebours depuis tes objectifs (base, construction, spécifique, affûtage, compétition, transition).
- Séance du jour adaptée au check-in du matin, semaines et mois modifiables jour par jour.
- Import des sorties (.fit, .tcx, .gpx, export complet Garmin en .zip) et analyse détaillée de chaque séance, avec « Ce que la séance t'a apporté » : dose utile réalisée, apport au bloc, efficacité en montée, seuil aérobie mesuré par la VFC.
- Suivi → « Ma progression » : profil par qualité, efficacité en montée sur 12 semaines, montées de référence, seuil aérobie (DFA-α1), apport au bloc, projection de la forme jusqu'à l'objectif, test sous-maximal de Lamberts.
- Séances à télécharger en .fit pour une montre ou un compteur Garmin.
- Onglet **Entraînement** (musculation) : séance en direct avec chronomètre, valeurs de la dernière fois, charge conseillée (double progression), RIR ou RPE par série, séries d'échauffement, dégressives et à l'échec, supersets, minuteur de repos (son, vibration, notification), records détectés pendant la séance ; routines et dossiers, programmes prêts à l'emploi (dont la prise de masse hiver 2026-2027) ; bibliothèque de 180 exercices et exercices perso ; historique avec calendrier, statistiques (volume, séries par muscle, carte du corps, 1RM estimés), mesures et photos de progression, calculateurs de disques et de 1RM, import et export au format Hevy (.csv). Chaque séance terminée rejoint les activités (charge, semaine, fil de la Communauté).

## Site privé entre amis

Le site n'accepte que les comptes avec e-mail inscrits dans la table `members`. Il n'y a plus de compte anonyme créé automatiquement.

À faire une fois dans Supabase (tableau de bord du projet) :

1. Authentication → Sign In / Providers : décocher **Allow anonymous sign-ins** et **Allow new users to sign up**.
2. SQL Editor : exécuter `supabase/coach.sql`, puis `supabase/prive.sql` (après `social.sql`, `partage.sql`, `board.sql` et `comments.sql` s'ils n'ont jamais été lancés).
3. Pour ajouter un ami : Authentication → Users → Add user (e-mail et mot de passe), puis dans le SQL Editor :
   `insert into public.members (user_id) select id from auth.users where email = 'ami@exemple.fr' on conflict do nothing;`

## Tes données

- La sauvegarde de ton compte (réglages, check-ins, sorties) est dans la table `coach`, lisible par toi seul. Elle contient des données de santé (VFC, FC de repos, sommeil, poids, douleur, maladie) : elle n'est jamais partagée.
- Les membres voient entre eux le plan de la semaine, le détail des sorties (sans les coordonnées GPS des montées) et les réglages utiles à l'analyse (FTP, FC max, FC seuil, poids, âge).
- Une copie reste aussi dans le navigateur. Sans compte (« Continuer sans compte »), tout reste sur l'appareil.

## Publication

Le site est servi par GitHub Pages depuis `main`. À chaque publication, mettre la même valeur dans `BUILD` (index.html) et dans `version.json` : c'est ce petit fichier que l'appli lit pour proposer la mise à jour.

Animations 3D d'exercices : ExerciseDB par AscendAPI (version gratuite, usage personnel non commercial, crédit obligatoire ; les GIF sont chargés depuis static.exercisedb.dev, rien n'est stocké ici). Dessins de secours : Everkinetic, licence CC BY-SA 4.0 (`vendor/exos`, voir `vendor/exos/LICENSE.md`). Carte des muscles : tracés de react-native-body-highlighter, licence MIT (`vendor/body-highlighter-LICENSE`).

Bibliothèques hébergées dans le dépôt : `vendor/supabase-2.119.2.js` (supabase-js, licence MIT) et la police Archivo (`vendor/fonts`, licence SIL OFL).

La synchronisation automatique Garmin ou Strava n'existe que dans la version de l'application ouverte depuis Claude.
