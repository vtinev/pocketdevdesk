# Changelog

## [0.23.0](https://github.com/vtinev/pocketdevdesk/compare/v0.22.1...v0.23.0) (2026-12-25)


### Features

* **chat:** copy a code block with one tap ([f9864d6](https://github.com/vtinev/pocketdevdesk/commit/f9864d67862d70719e5bba5436263cd8ca64ef69))

## [0.22.1](https://github.com/vtinev/pocketdevdesk/compare/v0.22.0...v0.22.1) (2026-12-23)


### Fixes

* **agents:** place each agent in its own folder so projects stay apart ([a4e1398](https://github.com/vtinev/pocketdevdesk/commit/a4e13980e8b31e8d4bfb7837a334621283a3c7c8))

## [0.22.0](https://github.com/vtinev/pocketdevdesk/compare/v0.21.0...v0.22.0) (2026-12-23)


### Features

* **app:** check less often and pause animations under battery saver ([19a2501](https://github.com/vtinev/pocketdevdesk/commit/19a250160cc0248e494fc2cf78184889ff562de1))


### Fixes

* **codex:** show commands run through stored helpers and backticks ([0cec16b](https://github.com/vtinev/pocketdevdesk/commit/0cec16b6ffe921e67e5b8be0e6dc7b46bf240d0b))

## [0.21.0](https://github.com/vtinev/pocketdevdesk/compare/v0.20.0...v0.21.0) (2026-12-22)


### Features

* **notify:** let every project float without tapping each one ([c89c712](https://github.com/vtinev/pocketdevdesk/commit/c89c712e0a8ea74d909d7035bbdd7ba9f5eec91b))


### Fixes

* **notify:** collapse the bubble from the chat's back arrow ([b73107a](https://github.com/vtinev/pocketdevdesk/commit/b73107a54068cb8d3cc9e4654a4b103be714f743))
* **pocketd:** pick a big png logo before a favicon ico ([9f662e8](https://github.com/vtinev/pocketdevdesk/commit/9f662e89cc0c1cd75fb129e69f60cbb76ad7fad1))

## [0.20.0](https://github.com/vtinev/pocketdevdesk/compare/v0.19.0...v0.20.0) (2026-12-22)


### Features

* **notify:** float a chat bubble per project, newest in front, switch agents inside ([6dff2dd](https://github.com/vtinev/pocketdevdesk/commit/6dff2ddeb80e6e2430614a926a7e476591bbe8d4))
* **notify:** float asks as bubbles with the chat, and an own sound ([ec9d600](https://github.com/vtinev/pocketdevdesk/commit/ec9d60090e3e802b781c0c289dd08c990ffa5274))
* **notify:** show the project's logo on its bubble ([f9f5bc7](https://github.com/vtinev/pocketdevdesk/commit/f9f5bc7c7120f5cc2496e7da964215ed28f96cb0))


### Fixes

* **notify:** float project bubbles with their own icon ([baffc08](https://github.com/vtinev/pocketdevdesk/commit/baffc087328af45e985277e4ec426dd0073b0d07))
* **notify:** keep a project's bubble while it has any agent ([27e46fc](https://github.com/vtinev/pocketdevdesk/commit/27e46fc97a441bd5b4a8f9cdf364195a94dffb8d))
* **notify:** make the ask sound softer, two gentle rising notes ([4be9dbb](https://github.com/vtinev/pocketdevdesk/commit/4be9dbb877a1c0af3c6a1837372f6d6663465685))

## [0.19.0](https://github.com/vtinev/pocketdevdesk/compare/v0.18.1...v0.19.0) (2026-12-18)


### Features

* **chat:** ask about the project from the chat menu ([a5bb0a1](https://github.com/vtinev/pocketdevdesk/commit/a5bb0a10d9d36452b4336908c0d43f06bd24bc45))
* **machines:** add ovchar as a source and give each source its icon ([40ee49e](https://github.com/vtinev/pocketdevdesk/commit/40ee49e160c860eaa9ad69459f13f32a85efd962))
* **machines:** show how to reach wsl on windows from the phone ([a3696ca](https://github.com/vtinev/pocketdevdesk/commit/a3696cacc97002401530a54131e5d27450aae24a))
* **new-agent:** show logos, what runs where, and start ovchar ([58ca788](https://github.com/vtinev/pocketdevdesk/commit/58ca7883a6a8a48920b49167d45c167880402497))
* **pocketd:** a supervisor that keeps sessions past the ssh connection ([ad8a685](https://github.com/vtinev/pocketdevdesk/commit/ad8a68519a286cc065d984c8b283f6873d0b4e76))
* **pocketd:** draw ovchar sessions and serve their screens ([bec0f46](https://github.com/vtinev/pocketdevdesk/commit/bec0f46832d4d8e94635b0be10b996f9abb461d6))
* **pocketd:** say whether a logout ends ovchar's sessions ([ff596b9](https://github.com/vtinev/pocketdevdesk/commit/ff596b94b5f3c1f8872442a54a7365d8c2c68cda))
* **pocketd:** serve the supervisor's sessions as a backend ([5a103c4](https://github.com/vtinev/pocketdevdesk/commit/5a103c4e35a2cb462bb3baba4aef055df676aa11))
* **pocketd:** start an ovchar launch once per request id ([6fbbf4d](https://github.com/vtinev/pocketdevdesk/commit/6fbbf4d7ee84d0e61f0e9619b9eabdb4e9d231e7))
* **update:** let people opt into pre-releases from settings ([20144b4](https://github.com/vtinev/pocketdevdesk/commit/20144b4a526e76af480438a928a943956e431f5c))


### Fixes

* **agents:** keep a failed session the phone started, with its reason ([718ed06](https://github.com/vtinev/pocketdevdesk/commit/718ed06b9a69bbd1c26c4d80be1e266086b0ffec))
* **agents:** read claude's trust prompt with its newer heading ([1f2e1f8](https://github.com/vtinev/pocketdevdesk/commit/1f2e1f892ab144d9f8b184eab28208751bad1c05))
* **ai:** tell the summary what ran, how it ended and that it was stopped ([b404c23](https://github.com/vtinev/pocketdevdesk/commit/b404c2359ac59246e0a7ba6563e054970a60eb11))
* **app:** say when ovchar is down and offer to start it again ([78411d0](https://github.com/vtinev/pocketdevdesk/commit/78411d0e0f8b5c0340c617c106dfee155d3ec618))
* **chat:** open file links and paths with spaces on the machine ([0b5522c](https://github.com/vtinev/pocketdevdesk/commit/0b5522cec51bf3fc8b6b3f27f54cb7ba8e2c41d6))
* **chat:** show a stopped turn as a notice, not as my message ([608a8ea](https://github.com/vtinev/pocketdevdesk/commit/608a8eac5b01e7b6a0d8bbed6d421df768cda8ae))
* **chat:** show another agent's report as a notice, not as my message ([1ece307](https://github.com/vtinev/pocketdevdesk/commit/1ece307acc419aae9a873410892b553a845da102))
* **files:** list a folder again on coming back and on a pull ([15a68b1](https://github.com/vtinev/pocketdevdesk/commit/15a68b1ea7b01e9793f77e60d11fa9d91c10beba))
* **home:** give an ended terminal's reason a second line ([55d2bb1](https://github.com/vtinev/pocketdevdesk/commit/55d2bb15cfb41a9d0c0167b360f9a1c6bf96bfd4))
* **home:** show why an ended terminal ended ([f51354e](https://github.com/vtinev/pocketdevdesk/commit/f51354e7d4caa3b3cb71d83a0ade3eed0d7e2a13))
* **machines:** allow ssh explicitly in the wsl firewall command ([e27e760](https://github.com/vtinev/pocketdevdesk/commit/e27e76023f6a04ddbc1729de23bdd1fc4a65cf5f))
* **machines:** give the address the card's width ([21df121](https://github.com/vtinev/pocketdevdesk/commit/21df121aaf5c6587a6910924f550fae24f4b0e5b))
* **new-agent:** keep start above the keyboard ([2505c1f](https://github.com/vtinev/pocketdevdesk/commit/2505c1fc352067c1ffe94a64dcacd857adb24cc8))
* **pocketd:** keep ovchar's socket where a logout leaves it ([6ac1ee6](https://github.com/vtinev/pocketdevdesk/commit/6ac1ee606f88847a2e6699844a9dbcc4bc87541e))
* **pocketd:** keep where a lost ovchar session ran ([7e9ee07](https://github.com/vtinev/pocketdevdesk/commit/7e9ee07d4cfca6b34ad39e4c72eeb5eb57707281))
* **pocketd:** tell the phone when a source stops or starts answering ([ed00601](https://github.com/vtinev/pocketdevdesk/commit/ed0060135901ba7d77f545ec45ce747873c5ce4f))
* **share:** fill in machines and agents as they connect ([074ef3f](https://github.com/vtinev/pocketdevdesk/commit/074ef3f785768aa3107f156b135256a55dda2653))
* **share:** go back to share to from a new agent that was not started ([9b5451e](https://github.com/vtinev/pocketdevdesk/commit/9b5451e72d32c9f544030682aeb0b70e91726007))
* **terminal:** keep the cursor row in view when the keyboard closes ([dd047f7](https://github.com/vtinev/pocketdevdesk/commit/dd047f79f4937fc110a01ab85b81d51fd1b0a23d))
* write a hyphen instead of an em dash in app text, docs and code ([ead129f](https://github.com/vtinev/pocketdevdesk/commit/ead129f9a51091bcbc2f8d4f7bdc8bba8749a93e))

## [0.18.1](https://github.com/vtinev/pocketdevdesk/compare/v0.18.0...v0.18.1) (2026-12-16)


### Fixes

* **agents:** answer only over a ready link ([9e87940](https://github.com/vtinev/pocketdevdesk/commit/9e879407b52c3fed71f52d09539cadd599d80bef))
* **android:** keep one model bridge per process and cancel a stuck generation ([47dad78](https://github.com/vtinev/pocketdevdesk/commit/47dad7808fbeeb1b55d1ab9efe8e82cac1cdbf95))
* **app:** pick up a model download that finished unseen, and refuse double starts and overwrites ([8f1a436](https://github.com/vtinev/pocketdevdesk/commit/8f1a436453db1539aac5305122cfb52a3338220c))
* **app:** time out a custom endpoint that stalls after its headers ([771c200](https://github.com/vtinev/pocketdevdesk/commit/771c200fe1e3370a7778565caae9fc489e289393))
* **ask:** answer claude and codex approvals with arrows then enter ([6496f9a](https://github.com/vtinev/pocketdevdesk/commit/6496f9a87dd9b68a506088679f8395da99283435))
* **chat:** keep unsure text as a draft and never send an edited first message ([b79cc62](https://github.com/vtinev/pocketdevdesk/commit/b79cc627265c2f4e1ed905781eb3f022215bb875))
* **context:** hide more secret names and key-shaped lines from the model ([f6e6ea7](https://github.com/vtinev/pocketdevdesk/commit/f6e6ea732017b7eb811d068d73f374e311031af3))
* **link:** close the jump host connection and report unreadable assets ([82e5f8d](https://github.com/vtinev/pocketdevdesk/commit/82e5f8dda1ced777c6735b5c7d6a35424f08ead3))
* **machines:** keep backing off until a link stays up a minute ([8f636e1](https://github.com/vtinev/pocketdevdesk/commit/8f636e13591187bc742697d226011e9ca9c7266e))
* **machines:** pin a tested host key only for the address it was seen at ([342ecb0](https://github.com/vtinev/pocketdevdesk/commit/342ecb0f799e6a0e47060ed9ebfaac39553e235f))
* **mods:** check a git mod's size before writing its files ([a358286](https://github.com/vtinev/pocketdevdesk/commit/a3582866bb1a0f211040a3cc77acdf462d0c418c))
* **mods:** end a timed out mod's whole process group ([a61e949](https://github.com/vtinev/pocketdevdesk/commit/a61e949a26dc3cd0fad376484a265938beaac50a))
* **mods:** keep bundled mod updating and mods unchanged by their own caches ([2a389c7](https://github.com/vtinev/pocketdevdesk/commit/2a389c7af933f30c70c7871a2e136060c15532f3))
* **mods:** read each machine and mod on its own and survive wrongly typed output ([4224449](https://github.com/vtinev/pocketdevdesk/commit/4224449131d7284f8afc5c1f98ae06c20c420ab4))
* **notify:** stop watching a machine that stays offline ([b9a1797](https://github.com/vtinev/pocketdevdesk/commit/b9a179788f02e06ec341ce4956618a17cbcf7706))
* **pocketd:** check a tmux pane's screen hash before its keys ([1fe6dc8](https://github.com/vtinev/pocketdevdesk/commit/1fe6dc8034f8dc2ed815077a14e20e9e0daf02ea))
* **pocketd:** run login shell snippets through sh so fish works ([77ac74c](https://github.com/vtinev/pocketdevdesk/commit/77ac74c5f4f374eadc0e1408e6bc963526c33e7d))
* **pocketd:** run summary clis with tools off, through sh, group killed ([b5ce2e8](https://github.com/vtinev/pocketdevdesk/commit/b5ce2e83746f1f7ba6e187f53a510985caa4bc05))
* **update:** give up on a stalled check or download ([5746968](https://github.com/vtinev/pocketdevdesk/commit/57469689999422770d48811e44e3b8027fcc089f))


### Performance

* **pocketd:** read only a log's tail for transcripts and summaries ([a2d42a5](https://github.com/vtinev/pocketdevdesk/commit/a2d42a50db8d24d7fce3f6ac0c332cc6adfa8197))

## [0.18.0](https://github.com/vtinev/pocketdevdesk/compare/v0.17.1...v0.18.0) (2026-12-16)


### Features

* **app:** download the model engine on demand and run models on the gpu ([ae326e9](https://github.com/vtinev/pocketdevdesk/commit/ae326e9ca73aba4eb500160313e550a9198c7834))

## [0.17.1](https://github.com/vtinev/pocketdevdesk/compare/v0.17.0...v0.17.1) (2026-12-16)


### Fixes

* **android:** leave x86 model libraries out of the apk ([57889f0](https://github.com/vtinev/pocketdevdesk/commit/57889f0cb8f198e9692d7e84e4e58b21e353c400))

## [0.17.0](https://github.com/vtinev/pocketdevdesk/compare/v0.16.2...v0.17.0) (2026-12-16)


### Features

* **app:** download open models and run them on the phone ([9a00380](https://github.com/vtinev/pocketdevdesk/commit/9a00380a9c6ff859b38dee0c4544fbc2599b4666))

## [0.16.2](https://github.com/vtinev/pocketdevdesk/compare/v0.16.1...v0.16.2) (2026-12-16)


### Fixes

* **app:** bundle no model engine and install on android 7 again ([d17b9fe](https://github.com/vtinev/pocketdevdesk/commit/d17b9fef7b58a90fd817720586f677643d795abe))
* **app:** send endpoint requests with a length and wait for projects on a cold ask ([c2149e9](https://github.com/vtinev/pocketdevdesk/commit/c2149e913f35867734371832347202c92d1f764c))
* start ml kit in release builds, plain endpoint errors and no secrets in ask context ([f8659ee](https://github.com/vtinev/pocketdevdesk/commit/f8659eed46af980e3fc0062359986d8720f15775))

## [0.16.1](https://github.com/vtinev/pocketdevdesk/compare/v0.16.0...v0.16.1) (2026-12-16)


### Fixes

* **android:** remove duplicate local_ai channel setup in onNewIntent ([f164998](https://github.com/vtinev/pocketdevdesk/commit/f164998f3196393493e28c7cad456c2bd17cfb58))

## [0.16.0](https://github.com/vtinev/pocketdevdesk/compare/v0.15.2...v0.16.0) (2026-12-16)


### Features

* add experimental on-phone AI, custom endpoints, and project Q&A ([0526ad8](https://github.com/vtinev/pocketdevdesk/commit/0526ad82423df720491cdaf16ff4a3ce0b249214))

## [0.15.2](https://github.com/vtinev/pocketdevdesk/compare/v0.15.1...v0.15.2) (2026-12-16)


### Fixes

* **app:** load the lines above a terminal's screen so it scrolls up ([7808d21](https://github.com/vtinev/pocketdevdesk/commit/7808d21f13641a4724989e17f16ccdfd94b80a06))
* switch agy's model from the phone through its own picker ([bb02f23](https://github.com/vtinev/pocketdevdesk/commit/bb02f2387d077228f1e863b821a6327ca2e65fdd))

## [0.15.1](https://github.com/vtinev/pocketdevdesk/compare/v0.15.0...v0.15.1) (2026-12-16)


### Fixes

* **app:** keep a terminal swipe under new output and rows in place on resize ([9e68896](https://github.com/vtinev/pocketdevdesk/commit/9e6889637647ee8de09a6d4bfa1ee19e3e6fc55b))

## [0.15.0](https://github.com/vtinev/pocketdevdesk/compare/v0.14.0...v0.15.0) (2026-12-16)


### Features

* **app:** keep project logos across restarts and draw mod widgets from pages ([fdf62f6](https://github.com/vtinev/pocketdevdesk/commit/fdf62f6ed54b4dff7294f014beef739623f41ed6))
* **app:** select and copy text in chats and terminals ([2c54dfc](https://github.com/vtinev/pocketdevdesk/commit/2c54dfcfece634d572f6abc0519d073021043d27))
* **pocketd:** answer codex folder trust, agy file writes and two questions ([970c843](https://github.com/vtinev/pocketdevdesk/commit/970c84376c04baaf5b1612958abfd3c760c89303))


### Fixes

* **app:** a slow tap or hold on a prompt answers it instead of opening actions ([5de3a51](https://github.com/vtinev/pocketdevdesk/commit/5de3a51ea0979d515b09275c2fd6129aac4ed533))
* **app:** draw agent symbols in the terminal and keep cells on pixels ([39b3f23](https://github.com/vtinev/pocketdevdesk/commit/39b3f23a76f049bc05a373f0f0ebbc7b4802393e))
* **app:** let the terminal view scroll while the agent keeps drawing ([4f2e319](https://github.com/vtinev/pocketdevdesk/commit/4f2e3193c852d1f7eb572af54022459b4d68b1af))
* **pocketd:** keep the branch when git is too slow for the counts ([6190aa7](https://github.com/vtinev/pocketdevdesk/commit/6190aa724094656732f16e81aa29c7a8b3d39dbe))

## [0.14.0](https://github.com/vtinev/pocketdevdesk/compare/v0.13.1...v0.14.0) (2026-12-16)


### Features

* **app:** group settings into cards and add a support section ([faf1ea5](https://github.com/vtinev/pocketdevdesk/commit/faf1ea5d6326fbf455d63a41f53ff7e7270b8eb0))
* **app:** hold a session to pin, summarize or end it ([9826975](https://github.com/vtinev/pocketdevdesk/commit/9826975346d64d70fe76d855226e83356fe16d60))
* **app:** terminal keys with ctrl, alt, an arrow pad and direct typing ([bd652c0](https://github.com/vtinev/pocketdevdesk/commit/bd652c0951311e5852a32daef608448d7457f161))
* **mods:** let a mod declare options and a bottom-bar button ([46763fe](https://github.com/vtinev/pocketdevdesk/commit/46763fe48a7a7aff6af1ad514eb1c6bd87ca8f02))
* **pocketd:** list every agent's skills and switch models over tmux ([285a9de](https://github.com/vtinev/pocketdevdesk/commit/285a9debb01ba579b4215df47cadc7af722af618))
* **pocketd:** summarize a session with a model run on the machine ([d963a06](https://github.com/vtinev/pocketdevdesk/commit/d963a069259de4b10b79b61ca812fbade000932c))


### Fixes

* **app:** keep offline agents, save prefs safely and close stray links ([780aa15](https://github.com/vtinev/pocketdevdesk/commit/780aa15011660b45be732fdeb94c112f67aeceee))
* **pocketd:** harden files, risk checks and prompt parsing ([095994d](https://github.com/vtinev/pocketdevdesk/commit/095994d4ffafd528d7e223e0f630dfa58305839c))

## [0.13.1](https://github.com/vtinev/pocketdevdesk/compare/v0.13.0...v0.13.1) (2026-12-16)


### Fixes

* **app:** add a machine from the plus when there is none ([8a5460c](https://github.com/vtinev/pocketdevdesk/commit/8a5460c5eab342088d245d211da20e1e271f0867))

## [0.13.0](https://github.com/vtinev/pocketdevdesk/compare/v0.12.0...v0.13.0) (2026-12-16)


### Features

* **app:** announce an agent that reports an error, off by default ([969e3c1](https://github.com/vtinev/pocketdevdesk/commit/969e3c1d7890f39ca8fd230e50e00fcc081eacdb))
* **app:** choose where a share goes, or start an agent with it ([fbe3b0e](https://github.com/vtinev/pocketdevdesk/commit/fbe3b0e5284fcaceb738ea5d7d434fbdd8efa18c))
* **app:** put a share into a chat's composer, never sending it ([70e6219](https://github.com/vtinev/pocketdevdesk/commit/70e6219552830a0ce28e5da6c67c3de17d4ccf4d))
* **app:** read shared items waiting on the phone ([a53fee4](https://github.com/vtinev/pocketdevdesk/commit/a53fee46d9b5376bf233e8f9e5772ba867162dcb))
* **app:** receive text and files shared from other apps ([5f25c08](https://github.com/vtinev/pocketdevdesk/commit/5f25c08dff7f55fd3ac71fe38e28e2aefe5a17bf))

## [0.12.0](https://github.com/vtinev/pocketdevdesk/compare/v0.11.0...v0.12.0) (2026-12-15)


### Features

* **app:** add mods from a git url, installed only by a hold ([32bdfd1](https://github.com/vtinev/pocketdevdesk/commit/32bdfd1156b3ca7a811fa469fec6ff27355a9903))
* **app:** add the mod gallery page to settings ([3f5aaf6](https://github.com/vtinev/pocketdevdesk/commit/3f5aaf65a5dcaa81d6bfcaebe66db0b6145d97f4))
* **app:** add the preview controller ([a51b817](https://github.com/vtinev/pocketdevdesk/commit/a51b817ee6715eacd6b857d6f6cd7469994b2feb))
* **app:** add the preview tunnel contract to links ([1044d54](https://github.com/vtinev/pocketdevdesk/commit/1044d54d64c5cc2c4c89422c057b08373616c6f4))
* **app:** add the web preview sheet ([2145a3f](https://github.com/vtinev/pocketdevdesk/commit/2145a3faa01280ee9051d6fdffadcc866eda4d1d))
* **app:** add typed calls for the mod gallery and git installs ([376bee7](https://github.com/vtinev/pocketdevdesk/commit/376bee7d48604ead963762073c732db8b00eb78d))
* **app:** become PocketDevDesk, a new app id ([6e88269](https://github.com/vtinev/pocketdevdesk/commit/6e88269c99567ffe8aa5a9ab49ba5e842964d8f5))
* **app:** carry hello's launch to the app ([4fa61a5](https://github.com/vtinev/pocketdevdesk/commit/4fa61a5e76c35a352e94c7812485511612976634))
* **app:** detect herdr-core and tmux when the link starts ([2a34084](https://github.com/vtinev/pocketdevdesk/commit/2a34084cd8311c622ca8dda7a72fbb080767ae7e))
* **app:** dim chat actions a backend does not offer, with the reason ([42ff436](https://github.com/vtinev/pocketdevdesk/commit/42ff4364c723c4f7c3088ea4e8d778cccc3f44cf))
* **app:** dim terminal and list actions a backend does not offer ([b92941b](https://github.com/vtinev/pocketdevdesk/commit/b92941b4bef51e73904a097da73b226e6baf0830))
* **app:** draw stat, list and meters mod widgets on android ([a658dd8](https://github.com/vtinev/pocketdevdesk/commit/a658dd8d5e57fd9f2d539c951d612b879b9aa918))
* **app:** feed stat, list and meters mod widgets to the home screen ([f2ee31e](https://github.com/vtinev/pocketdevdesk/commit/f2ee31e245acf068e686b14abc4011a5ff57aa1f))
* **app:** forward preview ports through the ssh worker ([8b2a61b](https://github.com/vtinev/pocketdevdesk/commit/8b2a61bdadaf45d1373cfb4260c3ae9cba0664b8))
* **app:** keep links open behind a preview with a close button ([f2becb4](https://github.com/vtinev/pocketdevdesk/commit/f2becb451e0e79daaa226eb76831757b44ed5241))
* **app:** list a machine's preview ports from the phone ([fd6c775](https://github.com/vtinev/pocketdevdesk/commit/fd6c7751003c7554b5347af21575189b2bb6c919))
* **app:** open a web preview from the chat menu ([d6aa586](https://github.com/vtinev/pocketdevdesk/commit/d6aa5864ea8ca126fcbc0338c414ab42a79804a7))
* **app:** propose a backend in the machine form ([f720195](https://github.com/vtinev/pocketdevdesk/commit/f720195ab37bd0c44d94fd0f968c5bdc39830e7d))
* **app:** read each agent's backend and capabilities ([b07b76e](https://github.com/vtinev/pocketdevdesk/commit/b07b76e1c8ed7e4b34c93b3492f0a86f974f3270))
* **app:** read stat, list and meters mod widgets ([21f604f](https://github.com/vtinev/pocketdevdesk/commit/21f604fe22e83891dee7c443cc480872fd8107ea))
* **app:** remember each mod's switch per version ([cbf3727](https://github.com/vtinev/pocketdevdesk/commit/cbf372734aaa0905d69c09d0350dbe30e94556a4))
* **app:** save a machine's backend and pass it to pocketd ([c3f4df7](https://github.com/vtinev/pocketdevdesk/commit/c3f4df730e64eafa9e3c73d51f3ae837dba40198))
* **app:** show what the machine has when testing it ([fed6afb](https://github.com/vtinev/pocketdevdesk/commit/fed6afb6257848c14b17a3a4456b79a859a06b8e))
* **app:** start new agents in tmux where the machine uses it ([1181cbc](https://github.com/vtinev/pocketdevdesk/commit/1181cbc982b41f6b60747325b3ad534e22fe7a62))
* **pocketd:** add pocketd backends to report herdr-core and tmux ([96369d6](https://github.com/vtinev/pocketdevdesk/commit/96369d65f8deb34ec51c4442161964e0158a1eea))
* **pocketd:** add pocketd mod new ([b7fade1](https://github.com/vtinev/pocketdevdesk/commit/b7fade1cd30ad1f1b0f39d4b496124c6e43394ac))
* **pocketd:** add the disk, git work and system load gallery mods ([e18c653](https://github.com/vtinev/pocketdevdesk/commit/e18c653828cb6385280bf3b079ba87d218621b81))
* **pocketd:** add the mod gallery catalogue ([330ae66](https://github.com/vtinev/pocketdevdesk/commit/330ae660784331bc418f0f40aac94db3fc8715d0))
* **pocketd:** add tmux pane addresses, list formats and the backend choice ([081047b](https://github.com/vtinev/pocketdevdesk/commit/081047be9f0fff15af0e9b6c1d7a34590db88cb6))
* **pocketd:** answer prompts in tmux panes ([d64db4b](https://github.com/vtinev/pocketdevdesk/commit/d64db4b003294d09a41bb49b35eef2ec3c3f6f92))
* **pocketd:** choose herdr-core, tmux or both with serve --backend ([7106bda](https://github.com/vtinev/pocketdevdesk/commit/7106bdaacf3594ee0629ddb6c29e7bceddb4b2af))
* **pocketd:** fetch and install git mods from the phone and pocketd mod add ([fbe8491](https://github.com/vtinev/pocketdevdesk/commit/fbe84916d78923c7f0dc1ece096227415f36d8f4))
* **pocketd:** fetch mods from git into a private stage ([98fff5c](https://github.com/vtinev/pocketdevdesk/commit/98fff5c1392a9db647ad65b74a191e76b72ac8f2))
* **pocketd:** install a fetched mod by its commit ([9471348](https://github.com/vtinev/pocketdevdesk/commit/94713486fa92898ab44896c7c798007bcf2fdfc6))
* **pocketd:** install and update gallery mods ([93c332c](https://github.com/vtinev/pocketdevdesk/commit/93c332c33c5f65147b549b6878652cbe6434f8f2))
* **pocketd:** list every tmux pane as a terminal ([bf6fadc](https://github.com/vtinev/pocketdevdesk/commit/bf6fadce00ae5b05ae74f510049dd814418e6b1e))
* **pocketd:** list the loopback ports a preview can open ([e548499](https://github.com/vtinev/pocketdevdesk/commit/e54849925d542c37f5235154b4bcdadab7b1cd8b))
* **pocketd:** list tmux panes beside herdr-core, polled only while watched ([2466f08](https://github.com/vtinev/pocketdevdesk/commit/2466f08a45b89fd41d34ecececef349a4230515f))
* **pocketd:** parse mod sources from git urls ([7f4d2e7](https://github.com/vtinev/pocketdevdesk/commit/7f4d2e7e64fc5f08bb15522f14b5e6413754d20a))
* **pocketd:** read a tmux pane's screen and history ([57f9201](https://github.com/vtinev/pocketdevdesk/commit/57f9201050dc8cb23a5a3c936d9f26b6d91b42e8))
* **pocketd:** read which process is in front of a pane ([92230e0](https://github.com/vtinev/pocketdevdesk/commit/92230e009aaa2b58d18aba940e4416b30f89beea))
* **pocketd:** remove gallery mods ([dfc51af](https://github.com/vtinev/pocketdevdesk/commit/dfc51afa30cd5033505fdc3ccd340f6c75675a66))
* **pocketd:** run tmux by argv with a time limit ([33a5bbd](https://github.com/vtinev/pocketdevdesk/commit/33a5bbd9bd2011c8ea660093482a6c8fa65a6cbc))
* **pocketd:** show a tmux agent as blocked when its screen asks ([b3ff2d4](https://github.com/vtinev/pocketdevdesk/commit/b3ff2d4bfc68fa3042da5ce3ba64f8e3d2927cba))
* **pocketd:** start agents in tmux ([95c5caf](https://github.com/vtinev/pocketdevdesk/commit/95c5caf2d1898c87c3dcb99e2e058f9a38dfcff6))
* **pocketd:** stop and end agents in tmux panes ([0d2649d](https://github.com/vtinev/pocketdevdesk/commit/0d2649dffa8639694be2946a3b68c47827ef8c03))
* **pocketd:** stream a tmux pane's screen while it is viewed ([f35afde](https://github.com/vtinev/pocketdevdesk/commit/f35afdecc1156097712e021b106f9c87f5683ba4))
* **pocketd:** tell the phone each agent's backend and what it can do ([aa8a1f2](https://github.com/vtinev/pocketdevdesk/commit/aa8a1f219a6381bd34e6e1f3b23686637087c389))
* **pocketd:** type into a tmux pane byte for byte ([ae65eb7](https://github.com/vtinev/pocketdevdesk/commit/ae65eb76ced4370c91f60d8a13e0415f851dfaac))
* **pocketd:** type into tmux panes from the phone, guarded and checked ([1ed32fb](https://github.com/vtinev/pocketdevdesk/commit/1ed32fb9161cc6f1dbc6edcf8bfab00fedfb79dc))


### Fixes

* **app:** keep the composer above the keyboard under a long prompt ([289b6f9](https://github.com/vtinev/pocketdevdesk/commit/289b6f904cfffa0e48216e7934ac61ee0fec7fa1))
* **app:** name the icon PocketDev so the launcher shows it whole ([456c522](https://github.com/vtinev/pocketdevdesk/commit/456c522bbec01648414e267ce329fc938cbde5ed))
* **app:** say once that a terminal is gone ([bacd692](https://github.com/vtinev/pocketdevdesk/commit/bacd6928be56edae2ac8370b80079f1e8a3b427e))
* **app:** say when an open terminal is gone instead of waiting ([cb5c36a](https://github.com/vtinev/pocketdevdesk/commit/cb5c36ae2ed541d83aad135e66e41fa1a8907b3d))
* **pocketd:** drop the bar claude draws beside a long question ([0d43b6b](https://github.com/vtinev/pocketdevdesk/commit/0d43b6b84b07e8972fb792743936df15de28cd93))
* **pocketd:** keep git work quiet unless git fails ([33454b7](https://github.com/vtinev/pocketdevdesk/commit/33454b7c952ceab57f93f8d1dcffe2d0812ca3d4))
* **pocketd:** say plainly when a git repository holds no mod ([b9524f7](https://github.com/vtinev/pocketdevdesk/commit/b9524f78707d3036ebd3a87703369808eebff4c5))
* **pocketd:** show a tmux claude working while it streams an answer ([8b4b7d4](https://github.com/vtinev/pocketdevdesk/commit/8b4b7d4b663558662f712d42513de240c080e8cd))
* show tmux agents working, name their panes, hide starting ones ([812e0f8](https://github.com/vtinev/pocketdevdesk/commit/812e0f8cb9e5215d41120914f8c007b912315962))

## [0.11.0](https://github.com/vtinev/pocket-herdr/compare/v0.10.1...v0.11.0) (2026-12-15)


### Features

* **app:** add a true black OLED theme ([30f68c3](https://github.com/vtinev/pocket-herdr/commit/30f68c3d2070b7a1912bba1d3f517e0d1ff9182d))
* **app:** carry agent run ids in links ([f51ad5c](https://github.com/vtinev/pocket-herdr/commit/f51ad5cae5b5c162aaafa2abb414c56528bfeba2))
* **app:** carry run ids in pocketd writes ([b5ba369](https://github.com/vtinev/pocket-herdr/commit/b5ba369f676655bf80580a403e9946ba96c33b49))
* **app:** handle changed host keys in the machine form ([a7d049d](https://github.com/vtinev/pocket-herdr/commit/a7d049d315c2ffc1d2a3a04c718ac3d576bb545e))
* **app:** restore drafts for the right chat run ([e11ab7c](https://github.com/vtinev/pocket-herdr/commit/e11ab7c348f2fec551eb8e007e1cea052bb9a1e4))
* **app:** show and confirm changed SSH host keys ([13a01a7](https://github.com/vtinev/pocket-herdr/commit/13a01a7a890fc0fe9e5a3fcf9ccaae8395c9831b))
* **app:** show when a chat agent ends or is replaced ([3b72dbd](https://github.com/vtinev/pocket-herdr/commit/3b72dbd34f465d21cd0f621e9eec051b7d820120))
* **app:** store draft identity and waiting drafts ([ed3694c](https://github.com/vtinev/pocket-herdr/commit/ed3694c40adb2a0b6969ed8439bd7d7a1ca8827b))
* **pocketd:** mint agent run ids ([6514bc9](https://github.com/vtinev/pocket-herdr/commit/6514bc9eb8bb4e62230413d3445bd97ff59e8387))
* **ssh:** replace a confirmed host key pin ([86ee89c](https://github.com/vtinev/pocket-herdr/commit/86ee89cdc83fa5e85e0cf0578c8a4e5932553080))
* **ssh:** report the presented key on a pin mismatch ([5b2153f](https://github.com/vtinev/pocket-herdr/commit/5b2153f787d63416aa93c9b10b93a0d0a04e3a03))
* **wire:** carry optional agent run ids ([c23632d](https://github.com/vtinev/pocket-herdr/commit/c23632ded9f7253395dd22faebccc8333474e9d4))


### Fixes

* **app:** bind answers to the displayed agent run ([af95825](https://github.com/vtinev/pocket-herdr/commit/af958259a9c350dd8c94674acbb2269bbcdc3412))
* **app:** bind chat writes to agent runs ([40576f7](https://github.com/vtinev/pocket-herdr/commit/40576f762b1834845b55061c41237d20d64be214))
* **app:** fit long trust prompts and mark partial diffs ([f7bb76b](https://github.com/vtinev/pocket-herdr/commit/f7bb76b9d218ea73659510491b5846026d81b6c4))
* **app:** follow the agent list across reconnects ([8a13103](https://github.com/vtinev/pocket-herdr/commit/8a13103454fc2f155a7f6e1019f62d7c6c7a703f))
* **app:** keep chat menu actions current ([7196d48](https://github.com/vtinev/pocket-herdr/commit/7196d4858faa064ddd7ed720c20d5df64f5fa624))
* **app:** keep prompt refusal reasons visible ([3f1e054](https://github.com/vtinev/pocket-herdr/commit/3f1e0543dc438c1f000960a7551785dcc8525927))
* **app:** keep the folder open when a typed path fails ([236f022](https://github.com/vtinev/pocket-herdr/commit/236f022dcb52a88bcaaf58721902abe0e160afe6))
* **pocketd:** an agent with no start time never shows an old chat ([572886c](https://github.com/vtinev/pocket-herdr/commit/572886cb2ff21b7529f1f72d181073cdccbb1e2d))
* **pocketd:** read a wrapped folder-trust path whole ([892bae5](https://github.com/vtinev/pocket-herdr/commit/892bae53113b456e02d901c2168fd0777200fd94))
* **pocketd:** reject writes for stale agent runs ([fa506db](https://github.com/vtinev/pocket-herdr/commit/fa506dbb611596c6d8dbf3787c46dc1c49b097c8))
* **pocketd:** wait only until the next activity refresh ([8d884a2](https://github.com/vtinev/pocket-herdr/commit/8d884a2194614bb4d6a6913c4dc38267973c012d))


### Performance

* **app:** limit retained paused chats ([7449fb9](https://github.com/vtinev/pocket-herdr/commit/7449fb902ec304740519daa9ad5f569db820b989))

## [0.10.1](https://github.com/vtinev/pocket-herdr/compare/v0.10.0...v0.10.1) (2026-12-13)


### Fixes

* **pocketd:** a new agent's chat no longer shows the previous one's ([b629bd5](https://github.com/vtinev/pocket-herdr/commit/b629bd5178fb70f20ee2f0ededaaed208672daf2))
* **pocketd:** a resumed agent's chat shows its history at once ([ce36ec2](https://github.com/vtinev/pocket-herdr/commit/ce36ec29e2c9be445149bd9ed905288f0d5440c2))

## [0.10.0](https://github.com/vtinev/pocket-herdr/compare/v0.9.2...v0.10.0) (2026-12-13)


### Features

* **app:** attached photos and files show as previews in the chat ([46a56af](https://github.com/vtinev/pocket-herdr/commit/46a56afac528ced71938343f184ffa041c510785))


### Fixes

* **pocketd:** a table in a codex answer no longer blocks the model sheet ([466ded7](https://github.com/vtinev/pocket-herdr/commit/466ded7d48755860da742b54078d6947e9007879))

## [0.9.2](https://github.com/vtinev/pocket-herdr/compare/v0.9.1...v0.9.2) (2026-12-13)


### Fixes

* **pocketd:** switching a codex model no longer reports a typed draft ([4b359f1](https://github.com/vtinev/pocket-herdr/commit/4b359f1c582276144c813d3183d6f8b1b7ca884a))

## [0.9.1](https://github.com/vtinev/pocket-herdr/compare/v0.9.0...v0.9.1) (2026-12-12)


### Fixes

* **app:** quotes in chat markdown readable on light themes ([16c6571](https://github.com/vtinev/pocket-herdr/commit/16c6571ade5055f4e445399a9b96996cf0990105))

## [0.9.0](https://github.com/vtinev/pocket-herdr/compare/v0.8.2...v0.9.0) (2026-12-12)


### Features

* **app:** attach any file to a message, not only photos ([3d90493](https://github.com/vtinev/pocket-herdr/commit/3d90493626e84f357f61744f03a6bb95630697b7))

## [0.8.2](https://github.com/vtinev/pocket-herdr/compare/v0.8.1...v0.8.2) (2026-12-12)


### Fixes

* **app:** a chat with no log found says so instead of no messages ([26fa264](https://github.com/vtinev/pocket-herdr/commit/26fa2642af2655c634be1389f5b3840dfe5d5e44))
* **pocketd:** chats resumed after a restart show their log again ([42ea1f7](https://github.com/vtinev/pocket-herdr/commit/42ea1f7e6e154c7b94956109a8275a895851f2f7))

## [0.8.1](https://github.com/vtinev/pocket-herdr/compare/v0.8.0...v0.8.1) (2026-12-11)


### Fixes

* **pocketd:** a new opencode session no longer shows the previous chat ([0003ec5](https://github.com/vtinev/pocket-herdr/commit/0003ec5e39dc9862449b3fcbc7cad9fd72b72c4d))
* **pocketd:** long messages to opencode send instead of never showing ([b18f544](https://github.com/vtinev/pocket-herdr/commit/b18f544fe4ede5f8fc86c0c48781ff9d1fa52ef3))

## [0.8.0](https://github.com/vtinev/pocket-herdr/compare/v0.7.0...v0.8.0) (2026-12-11)


### Features

* **app:** edit notes and text files on your machines from the phone ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))
* **app:** home screen widgets for your agents, what needs you first ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))
* **app:** mods can draw home screen widgets, plan quotas as usage rings ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))
* **app:** refresh the agents widget from the home screen ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))
* **mods:** plan quotas shows provider logos, copilot and "% used" ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))


### Fixes

* **mods:** a mod opened while its machine reconnects waits instead of failing ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))
* **mods:** plan quotas loads in under a second where ipv6 lookups stall ([2ea3e82](https://github.com/vtinev/pocket-herdr/commit/2ea3e82062423d88769c3a0e501319a9c8bdb2ae))

## [0.7.0](https://github.com/vtinev/pocket-herdr/compare/v0.6.1...v0.7.0) (2026-12-11)


### Features

* **chat:** switch an agent's model from a sheet of its models ([8c29f33](https://github.com/vtinev/pocket-herdr/commit/8c29f331c386165b34fdb6c03fc325dc55c84305))
* **pocketd:** opencode agents get a native chat ([8c29f33](https://github.com/vtinev/pocket-herdr/commit/8c29f331c386165b34fdb6c03fc325dc55c84305))
* **pocketd:** switch an agent's model through its own picker ([8c29f33](https://github.com/vtinev/pocket-herdr/commit/8c29f331c386165b34fdb6c03fc325dc55c84305))


### Fixes

* **chat:** an unsure send says so under the message only, not in a toast as well ([8c29f33](https://github.com/vtinev/pocket-herdr/commit/8c29f331c386165b34fdb6c03fc325dc55c84305))
* **pocketd:** a slash command and a codex session's first message confirm without a false alarm ([8c29f33](https://github.com/vtinev/pocket-herdr/commit/8c29f331c386165b34fdb6c03fc325dc55c84305))

## [0.6.1](https://github.com/vtinev/pocket-herdr/compare/v0.6.0...v0.6.1) (2026-12-11)


### Fixes

* **chat:** a chat out of order heals on the next open instead of staying ([82c0ff6](https://github.com/vtinev/pocket-herdr/commit/82c0ff6034647bd654be604b38b2c590258a2ed7))
* **pocketd:** an agent started from the phone gets its project's space in herdr-app ([82c0ff6](https://github.com/vtinev/pocket-herdr/commit/82c0ff6034647bd654be604b38b2c590258a2ed7))
* **terminal:** a full-screen agent's terminal scrolls with a swipe ([82c0ff6](https://github.com/vtinev/pocket-herdr/commit/82c0ff6034647bd654be604b38b2c590258a2ed7))

## [0.6.0](https://github.com/vtinev/pocket-herdr/compare/v0.5.0...v0.6.0) (2026-12-10)


### Features

* **chat:** images pasted from the keyboard attach to the message ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))
* **mods:** a mod can name an icon, plan quotas shows a gauge ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))


### Fixes

* **chat:** prompt cards show the whole question and every option in full ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))
* **chat:** what you type is kept when you leave a chat or the app closes ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))
* **home:** a workspace's logo and branch come from its own folder ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))
* **home:** projects and names match herdr-app, terminals sit in their project ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))
* **pocketd:** names and workspaces match herdr-app, the phone-only rename is gone ([523b535](https://github.com/vtinev/pocket-herdr/commit/523b5352f3be2a671ff09d711b17401b0d639825))

## [0.5.0](https://github.com/vtinev/pocket-herdr/compare/v0.4.0...v0.5.0) (2026-12-10)


### Features

* **home:** an agent card names its project's git branch ([fc53d27](https://github.com/vtinev/pocket-herdr/commit/fc53d27d720009de5fa6941364ae636e26fef995))
* **settings:** themes are preview tiles in their own colours ([e092591](https://github.com/vtinev/pocket-herdr/commit/e09259168a82faff4baa20a8d9c43a70f8e13941))
* **theme:** nord, gruvbox and catppuccin, each theme with its own terminal colours ([a6bf638](https://github.com/vtinev/pocket-herdr/commit/a6bf638b8d7dc251ea4e195c7d1c796490d36622))
* **update:** the app updates itself and shows what's new ([c2e1926](https://github.com/vtinev/pocket-herdr/commit/c2e1926a710294b082aa6dffb2580ddae0633732))


### Fixes

* **home:** card answer buttons keep the app's font ([47b96c6](https://github.com/vtinev/pocket-herdr/commit/47b96c69cd293c712e7b924f9a77001fd15a5635))
* **update:** what's new waits for the first frame, the download runs in isolate.run ([1d2b831](https://github.com/vtinev/pocket-herdr/commit/1d2b8310fad5996815ca303f70c72a08cfc42eb5))

## [0.4.0](https://github.com/vtinev/pocket-herdr/compare/v0.3.0...v0.4.0) (2026-12-10)


### Features

* **chat:** files move into More, so the title gets more of the header ([d8877c5](https://github.com/vtinev/pocket-herdr/commit/d8877c57449a27f566c3b6ee5f4ff67c452502bc))
* **chat:** the title gets the header's width, the logo rides with the model ([2600149](https://github.com/vtinev/pocket-herdr/commit/2600149031612d0e74cb8ad69a89082434874e28))
* **home:** idle agents fold away under what needs attention ([07bd875](https://github.com/vtinev/pocket-herdr/commit/07bd875a2a237e5e5e6252c002540ac9f65fc32d))
* **settings:** choose the chat and terminal text sizes ([09c0237](https://github.com/vtinev/pocket-herdr/commit/09c023751618ae44c7584ecba97a3a981d68b266))
* **theme:** a warm graphite default with an ivory accent, not blue ([856dd43](https://github.com/vtinev/pocket-herdr/commit/856dd43878d474602abd8bc7658cd5312c0b1764))
* **theme:** light is warm paper with an ink accent, not blue ([17e93bd](https://github.com/vtinev/pocket-herdr/commit/17e93bdff07cf199893abaea1cc734cd8e0a3a19))


### Fixes

* **chat:** a cut diff says it shows its start, and only its own cut counts ([7952d7e](https://github.com/vtinev/pocket-herdr/commit/7952d7ec4f99e2ac750cf5e4370a9d7cc91d912b))
* **chat:** a terminal view keeps the cursor's row in sight ([c17f401](https://github.com/vtinev/pocket-herdr/commit/c17f401c69a11e0a8b2560905b81374adfe90c58))
* **chat:** show codex's async questions and their options ([caec75f](https://github.com/vtinev/pocket-herdr/commit/caec75f233fae11f9a5a882d568831a74af0d1da))
* **home:** a fine mod strip is plain text, not green ([fa6dd32](https://github.com/vtinev/pocket-herdr/commit/fa6dd32f939f737c344d926cc06b347bd560ae4a))
* **home:** compact answer buttons on the cards, the touch area stays 48 dp ([6018d66](https://github.com/vtinev/pocket-herdr/commit/6018d66dd5393a2673736e9e4a3f7fb874dc3703))
* **home:** the app hanging up in the background is no last seen ([3d15c4a](https://github.com/vtinev/pocket-herdr/commit/3d15c4a311bac2c05cfae4294995883c29cc4505))
* **keys:** a key press cut off by a dropped link is unsure, not failed ([ef602ee](https://github.com/vtinev/pocket-herdr/commit/ef602ee7501a7307b4492c3e1eb9f34239f150e7))
* **machines:** a changed key's hint fits the jump host and names the way out ([4c4b611](https://github.com/vtinev/pocket-herdr/commit/4c4b611194f80a80b238ff28fcc4ba1ac3df069a))
* **notify:** the status bar shows the crook, not a shrunken launcher icon ([4c3e769](https://github.com/vtinev/pocket-herdr/commit/4c3e769e0a6dba8e031beb834ff59a9ee60f3044))
* **notify:** the watching service shows the crook in the status bar too ([a07ca83](https://github.com/vtinev/pocket-herdr/commit/a07ca83995e297f3600645c505cbbb5416d9c0a9))
* **send:** a paste marker left in the box is no proof a new paste landed ([84f9e55](https://github.com/vtinev/pocket-herdr/commit/84f9e558ce813bd6ca41843b834b26f4b7f87b25))
* **settings:** size choices fit on one line and span the width ([aedea5e](https://github.com/vtinev/pocket-herdr/commit/aedea5e6de800dda1d195aa4314eefd6825de246))


### Performance

* **chat:** a subagent thread drops its stream in the background ([466b692](https://github.com/vtinev/pocket-herdr/commit/466b692996f2c86842409caaf667d674a400fa1e))

## [0.3.0](https://github.com/vtinev/pocket-herdr/compare/v0.2.0...v0.3.0) (2026-12-10)


### Features

* **ask:** a tap on a hold button says hold to confirm ([4cd4acb](https://github.com/vtinev/pocket-herdr/commit/4cd4acbedd91e2f31df4c8566290504a523faac8))
* **chat:** type commands without capitals or autocorrect ([e68e985](https://github.com/vtinev/pocket-herdr/commit/e68e985c83a93b84d28be965f08da8a5c20f22c8))
* **files:** filter a folder or type a path to open ([bbe25e8](https://github.com/vtinev/pocket-herdr/commit/bbe25e8f0c906295399908a9a9e6564a6e52ee0e))
* **home:** show quiet working agents and when a machine was last seen ([6a99ad2](https://github.com/vtinev/pocket-herdr/commit/6a99ad240850c2bee3c70256d5a96b2aa3d8996e))


### Fixes

* **ask:** a claude approval needs its footer as the last line ([3f3ee8d](https://github.com/vtinev/pocket-herdr/commit/3f3ee8dc04a30f56e507bd1484730a490f465c1a))
* **ask:** a dropped answer says look again and unavailable choices stay dimmed ([802f4c5](https://github.com/vtinev/pocket-herdr/commit/802f4c5e083a25a64c28ca9e0fc4b3fa294d6058))
* **ask:** rate wrapped, nested and path-prefixed destructive commands high ([232555e](https://github.com/vtinev/pocket-herdr/commit/232555ed4759878f1dd5d326be0399123a7fb4f4))
* **chat:** a subagent thread keeps its older pages through live updates ([073a301](https://github.com/vtinev/pocket-herdr/commit/073a301d214e6f734b9c26ddd7bcd49a9aaba468))
* **chat:** keep drafts, unsure messages and the first message after leaving ([ed7176d](https://github.com/vtinev/pocket-herdr/commit/ed7176d3c559b1feca1c47dd96fe1f978d58705e))
* **chat:** wide tables scroll sideways and wrap long cells ([f670a85](https://github.com/vtinev/pocket-herdr/commit/f670a853df0742865824463dc4b82d54d6700fde))
* **keys:** never press keys again that may already have landed ([71dd128](https://github.com/vtinev/pocket-herdr/commit/71dd1289cbeec8f03ebfe8163490c8907e998b00))
* **link:** a link that stops answering is closed and its calls fail ([7560152](https://github.com/vtinev/pocket-herdr/commit/75601527ed49d32a1418ea8541bfc885c466c95d))
* **link:** pin the jump host's key and refuse a changed one ([f7387e5](https://github.com/vtinev/pocket-herdr/commit/f7387e5616f9779d8f60463b7d7a38a19c55927d))
* **pocketd:** time out hc calls and type lines into shells directly ([fad3ebf](https://github.com/vtinev/pocket-herdr/commit/fad3ebfd8a501818f7b78611ae9962acc3d3d138))
* review findings on sends, timeouts, keepalive and reused addresses ([dc2ec1f](https://github.com/vtinev/pocket-herdr/commit/dc2ec1fb48d224a8065676b36012d150729226b5))
* **send:** never press enter for a paste that did not show in the input ([fb39a0d](https://github.com/vtinev/pocket-herdr/commit/fb39a0d05dc46f979480fad367ebf978695a3236))


### Performance

* **app:** close links and chat streams when the app is in the background ([c27802f](https://github.com/vtinev/pocket-herdr/commit/c27802f862793f0dbf955764158b2ead9430709c))
* encode caches and photos off the ui isolate and cap huge diffs ([150ef45](https://github.com/vtinev/pocket-herdr/commit/150ef45f2cd29a9b9dccf0cde0c97cd0ef221f30))

## [0.2.0](https://github.com/vtinev/pocket-herdr/compare/v0.1.1...v0.2.0) (2026-12-10)


### Features

* **agy:** answer agy permissions and questions from the phone ([e5230c7](https://github.com/vtinev/pocket-herdr/commit/e5230c7a0ef8a210e142b0a95cff575f8af2e818))
* **agy:** show antigravity agents as a native chat ([a62ed74](https://github.com/vtinev/pocket-herdr/commit/a62ed7472ec496b2e93ad3dc952cf25f94bb08b1))
* **agy:** show what a working agent's screen has ahead of its log ([e80cac8](https://github.com/vtinev/pocket-herdr/commit/e80cac89a6a6b1911556729feecde0b858922fcb))
* **app:** replace default launcher icon with the crook mark ([74ba8fe](https://github.com/vtinev/pocket-herdr/commit/74ba8fe081c07a5e39f24cc4f27184e4f725b3cd))
* **ask:** answer a multi-select tab of a claude question from the phone ([a987591](https://github.com/vtinev/pocket-herdr/commit/a98759124613c4598b891a589280767e1e90fcde))
* **chat:** attach a photo to a message ([077c3aa](https://github.com/vtinev/pocket-herdr/commit/077c3aa7a55746d468e6b1afc3910dd1654d0883))
* **chat:** attach several photos, shown above the input ([ce221d2](https://github.com/vtinev/pocket-herdr/commit/ce221d233bf81d1cdf3ba72e3793e47ede2d1a50))
* **chat:** fold a stretch of work into one row ([fbe3c26](https://github.com/vtinev/pocket-herdr/commit/fbe3c2618643a2f8371e35b98638561bb4290d5b))
* **chat:** rename an agent and end it with a hold ([81da243](https://github.com/vtinev/pocket-herdr/commit/81da243cec6b7e237acaddd844bdbf298813e413))
* **chat:** show a sent message at once and confirm it from the agent ([580315f](https://github.com/vtinev/pocket-herdr/commit/580315f9769db63710cc7411221b5267e1f04e53))
* **chat:** show claude and codex live status, step and subagents ([6bd3238](https://github.com/vtinev/pocket-herdr/commit/6bd32381f678ae2582d04c930d547137e5d1c788))
* **chat:** show the model and give the chat a calmer, sheet-style look ([012eb86](https://github.com/vtinev/pocket-herdr/commit/012eb86e846c3f61e33e4a882ab5fc9540253f98))
* **chat:** show what was picked when an agent's question is answered ([822eee1](https://github.com/vtinev/pocket-herdr/commit/822eee15ec85a5012a6f3d5c5404d2fb06327421))
* **chat:** suggest commands, show their panels, and accent files and links ([7b162fa](https://github.com/vtinev/pocket-herdr/commit/7b162fad9260194b7c6335a3bced790900b6f919))
* **claude:** answer an agent's multiple-choice question from the phone ([9311831](https://github.com/vtinev/pocket-herdr/commit/9311831df23dde5de1159813554d13ee23f9def7))
* **claude:** answer multi-select and tabbed questions from the phone ([52efbf1](https://github.com/vtinev/pocket-herdr/commit/52efbf147bf4d54975359faf8621dd5648069688))
* **claude:** answer the folder-trust screen from the phone, with a hold ([82b2f27](https://github.com/vtinev/pocket-herdr/commit/82b2f2793cdbb18fad2d8d5038f171ec570e7b68))
* **claude:** open a subagent's own thread ([b16c1b9](https://github.com/vtinev/pocket-herdr/commit/b16c1b9f4400cdf37a580d3b59b709a616f9359b))
* **codex:** answer codex questions from the phone ([622ec49](https://github.com/vtinev/pocket-herdr/commit/622ec49b6561aeb553cf81acd89a5d00de18c267))
* **files:** browse and read files on a machine ([0b144c7](https://github.com/vtinev/pocket-herdr/commit/0b144c7f49aaa47666facb01249847cd9a9e08a1))
* **files:** open the folder above from the title, outside home too ([4b4fa32](https://github.com/vtinev/pocket-herdr/commit/4b4fa32f87e10824c9e6bedf4af794bb460f9c5f))
* **files:** save any file from a machine to the phone ([ddd9d1f](https://github.com/vtinev/pocket-herdr/commit/ddd9d1f6854426a6cf52a2fbc5fc6e2d4a2409fd))
* **home:** allow several waiting agents at once from a confirm sheet ([c00aca5](https://github.com/vtinev/pocket-herdr/commit/c00aca585c90f113087d631c5860b4bcea9ff8b0))
* **home:** start a new agent in a folder ([d3e55b2](https://github.com/vtinev/pocket-herdr/commit/d3e55b212194c7f3059b2dd0c1891593764ed790))
* launch and open plain terminals from the phone ([7b21348](https://github.com/vtinev/pocket-herdr/commit/7b213482b12514eb1fc568914d08b9c8e21bb18a))
* **mods:** list and run mods on a machine ([bd31365](https://github.com/vtinev/pocket-herdr/commit/bd31365a3296ec95cabdd7f6c08ff92949f71bd1))
* **mods:** show mods and plan quotas ([a96c99b](https://github.com/vtinev/pocket-herdr/commit/a96c99b76ac5658f384d8d421ff92fc236d9095b))
* **notify:** notify when an agent needs the person ([e6a4ad8](https://github.com/vtinev/pocket-herdr/commit/e6a4ad8596d77033714d8e68aac23b84fcfaad0d))
* **pane:** type into an agent's screen from the phone ([cc32b12](https://github.com/vtinev/pocket-herdr/commit/cc32b12e4c0734d11cc1abd98e0961239db3ec63))
* **pocketd:** list installable agents and start one in a folder ([c2dbf19](https://github.com/vtinev/pocket-herdr/commit/c2dbf19deca2ae942eeff35426f3e6b1258212cf))
* **pocketd:** list the agent's commands and drive command panels ([fa898b0](https://github.com/vtinev/pocket-herdr/commit/fa898b02488b9502ff404939d70c6f1c41dce2e4))
* **pocketd:** stream a terminal's screen while it is viewed ([5985896](https://github.com/vtinev/pocket-herdr/commit/5985896a36208e3dbe3f95a88176216092f9c4f7))
* **pocketd:** tell the app a project's branch, upstream distance and logo ([05a5c6b](https://github.com/vtinev/pocket-herdr/commit/05a5c6b4341b6a4b3ac9bbb1999bdc64bcc2582d))
* **projects:** find logos where the owner's projects keep them, and draw svg ([6c22e05](https://github.com/vtinev/pocket-herdr/commit/6c22e0527c54fa5275ab886ca2f2d5800143cd38))
* **projects:** remember opened folders and open one from a machine ([7448d48](https://github.com/vtinev/pocket-herdr/commit/7448d48445efbf3b7cd105ff09ba0c3a6ce4efae))
* **projects:** see projects and start agents in them ([f8cdb94](https://github.com/vtinev/pocket-herdr/commit/f8cdb9432a4d0180ef4bc1840d3f1ae31178264b))
* **projects:** show each project's logo and branch ([8ca33e3](https://github.com/vtinev/pocket-herdr/commit/8ca33e30f142dff3703e7af10fafe8b8ada00cd5))
* **settings:** themes, including Terminal ([60be8a4](https://github.com/vtinev/pocket-herdr/commit/60be8a4ec067dae175dded020b6fdf6405fed6d0))
* **start:** show sessions started from the phone in the desk app ([9a3d41c](https://github.com/vtinev/pocket-herdr/commit/9a3d41cd8202a46840ccd0bcb64ea4d039a75dbe))
* **terminal:** clear the line on send, put it back if refused ([8871d62](https://github.com/vtinev/pocket-herdr/commit/8871d623254bb22f14a9da0f2118a77fe3e96d28))
* **terminal:** draw the real terminal with its colours and icons ([dbedad2](https://github.com/vtinev/pocket-herdr/commit/dbedad2292de006fa0d42254e4d953d099155dd7))
* **update:** tell the person when a newer release is out ([2e6772d](https://github.com/vtinev/pocket-herdr/commit/2e6772daa91be053fb2edf315ee0c0c083a01849))


### Fixes

* a prompt the phone can't read says open it to answer ([834149c](https://github.com/vtinev/pocket-herdr/commit/834149c296217218fbf2fd3dbabc5d08b845e376))
* **agy:** enter only off the write-in row; codex: strict strip match, a different picker is shown not dropped ([7c7405e](https://github.com/vtinev/pocket-herdr/commit/7c7405ef55231e8a98ae50af7bb0e42f50956bfe))
* **ask:** an answer to an ended agent counts as a gone prompt ([b98badc](https://github.com/vtinev/pocket-herdr/commit/b98badc28e27a141609802e9accc95fd46d69ff6))
* **ask:** call the button of a multi-select tab next ([7083a12](https://github.com/vtinev/pocket-herdr/commit/7083a12cc9a950c273702556d2370adb018d1a12))
* **ask:** keep looking for a prompt drawn after the agent blocks ([6546e35](https://github.com/vtinev/pocket-herdr/commit/6546e35d1df478f1a496420a681a5d320f32e6c3))
* **ask:** read claude's folder trust with a lower-case footer ([cbdcb3a](https://github.com/vtinev/pocket-herdr/commit/cbdcb3af8f7ce7215614a282a1c94e2fc45203a9))
* **chat:** a chat without a log yet waits quietly and picks it up ([de3614c](https://github.com/vtinev/pocket-herdr/commit/de3614c69a31512fc39bd5252f4382b81ac9d1d5))
* **chat:** a new agent never shows another agent's history ([0f7fa5a](https://github.com/vtinev/pocket-herdr/commit/0f7fa5a0d6226dadbfcadb7ee03b4dd79aac25f1))
* **chat:** compact markdown, tappable links, smaller chat title ([2822782](https://github.com/vtinev/pocket-herdr/commit/2822782ce265818e6b2b424fa830bd57b37532ca))
* **chat:** confirm a message claude takes in mid-turn ([a099b01](https://github.com/vtinev/pocket-herdr/commit/a099b014db07f28240d488f55dfab1ffeb023858))
* **chat:** end says gone only when the terminal is gone ([d9cb7cf](https://github.com/vtinev/pocket-herdr/commit/d9cb7cfe4edfd819acc0413a21ca79a45d481bd5))
* **chat:** find a claude log by the pid running in the terminal ([384030c](https://github.com/vtinev/pocket-herdr/commit/384030c1f71eac5f3fcc4d132a291251acbbe190))
* **chat:** follow a reconnect that lands during the first subscribe ([6ac9065](https://github.com/vtinev/pocket-herdr/commit/6ac9065871e54ea923af1d50e1bc3426fab19dc9))
* **chat:** follow the claude session into a new log ([a295555](https://github.com/vtinev/pocket-herdr/commit/a2955554286a0625447680ee0dfeb41efbee4284))
* **chat:** keep a command's panel clean while keys are pressed ([ec853fb](https://github.com/vtinev/pocket-herdr/commit/ec853fb8701d1b83ac026b1a766433432659d059))
* **chat:** leave the keyboard closed when coming back to the app ([0653e59](https://github.com/vtinev/pocket-herdr/commit/0653e59cd4db9d8158a6b91c9afc1d131ff068b7))
* **chat:** live status survives hour-long runs and ignores list items ([8a7e4cd](https://github.com/vtinev/pocket-herdr/commit/8a7e4cda68b0591bc7c9024915acd103d68c98ef))
* **chat:** live view shows only the current step, keeps it visible, never stale ([002bc02](https://github.com/vtinev/pocket-herdr/commit/002bc02d5ca38bf8bd5bdce351b298845b70f766))
* **chat:** make the command panel quick and readable ([c3c429a](https://github.com/vtinev/pocket-herdr/commit/c3c429a3e93d6588b640af60f099db80aabc27fc))
* **chat:** open chats from the home list, add provider logos and Inter font ([af01f36](https://github.com/vtinev/pocket-herdr/commit/af01f364ddcb49f7001fdb651d5f597ad25a714c))
* **chat:** point at the screen when the agent needs you without a card ([a598345](https://github.com/vtinev/pocket-herdr/commit/a5983455f88b6194a37bffe2aad7972fa5c99ce6))
* **chat:** saved-copy banner on threads, own-route end, offline-dimmed menu ([e39bdc8](https://github.com/vtinev/pocket-herdr/commit/e39bdc8eef66a5fb99b8c734dad10798d218f864))
* **chat:** show the new session when the agent starts a new log ([2ddc6be](https://github.com/vtinev/pocket-herdr/commit/2ddc6befc0f200ce7b47c57b82f90f6422ecf195))
* **chat:** tell agents apart by process start, never adopt a neighbour's log ([cf7e844](https://github.com/vtinev/pocket-herdr/commit/cf7e844e222c18c1b1f2416a9dc27191283027ad))
* **claude:** a permission is never shown as a question, wrapped questions, safe retry ([5cf7b9f](https://github.com/vtinev/pocket-herdr/commit/5cf7b9f579b01062298747aa792f7994a5ae14c9))
* **claude:** a single-choice timeout is unconfirmed, a failed enter says check the desk ([c8329d3](https://github.com/vtinev/pocket-herdr/commit/c8329d36423c00ce8555ec49201aab42fd81773a))
* **claude:** never a second enter, unconfirmed walks keep the card, tabs reread ([218fc4c](https://github.com/vtinev/pocket-herdr/commit/218fc4c12b7b41d752b47e5e2be8d5285c945642))
* **claude:** no live screen for a subagent thread, plain no-log text ([0ff87f3](https://github.com/vtinev/pocket-herdr/commit/0ff87f359d5a7a3a0e042aa36104324966fcb087))
* **claude:** trust no exits with esc, yes checks the cursor, stricter screen and log match ([bae380a](https://github.com/vtinev/pocket-herdr/commit/bae380ad016c926870e21bd5fca679af6fa800c0))
* **claude:** trust yes waits for the cursor and can be retried after an error ([1663d86](https://github.com/vtinev/pocket-herdr/commit/1663d869c5aa43b072b93e7316e41aaf035e65f8))
* **files:** name only the machine under the root folder ([6f0e349](https://github.com/vtinev/pocket-herdr/commit/6f0e349edec2abb4ce61faca637052d02719a98f))
* **files:** use this folder waits for the folder's real path ([cec78aa](https://github.com/vtinev/pocket-herdr/commit/cec78aa254b1c2fad268f38840997c3b19c13594))
* **home:** bulk sheet shows what it approves and waits for a settled list ([cf995fd](https://github.com/vtinev/pocket-herdr/commit/cf995fd1de7accae534e5a4a5730b2e732b52063))
* **home:** the bulk sheet never stays stuck after sending ([8f09152](https://github.com/vtinev/pocket-herdr/commit/8f09152d33573fbcf13c13f1400cb5aef706d816))
* **link:** close the old ssh connection on reconnect instead of leaking it ([0a673e0](https://github.com/vtinev/pocket-herdr/commit/0a673e0de043498bfba44abe06adf7906393ce23))
* **notify:** announce a turn that ends as done as finished ([2ad8cfd](https://github.com/vtinev/pocket-herdr/commit/2ad8cfddf35bc56f6385c45352981f9cc1e347b5))
* **notify:** keep watching in the background through a dropped link ([d5e3614](https://github.com/vtinev/pocket-herdr/commit/d5e3614178ba7b4a87fb44d2a83fd24b0997b17a))
* **pane:** after an enter, a failure is unsure and never clears ([d58534a](https://github.com/vtinev/pocket-herdr/commit/d58534af8d5fe06244de5ab5b1b10b68df764fed))
* **pane:** confirm a message left the box, clear a refused paste fully ([6483aff](https://github.com/vtinev/pocket-herdr/commit/6483affdc6eabea1d730e8affe7bff261545ba44))
* **pane:** every enter is checked against a fresh screen and status ([0781a48](https://github.com/vtinev/pocket-herdr/commit/0781a481953b08fbcdf69fa8d685a4c3afa57b98))
* **pane:** keys check the screen only when the agent needs you ([6c45b67](https://github.com/vtinev/pocket-herdr/commit/6c45b6768dc4e37a3a318076359e7f4e2bb2c3f2))
* **pane:** messages send again; only a prompt or needs-you refuses ([749a881](https://github.com/vtinev/pocket-herdr/commit/749a8811ab280268aca55f892f5239061338a704))
* **pocketd:** bound the screen stream and never hash unsent output ([a2775e9](https://github.com/vtinev/pocket-herdr/commit/a2775e9da033b6cd99a5153db3f9ed87cf8eca2f))
* **pocketd:** no branch for a detached head, refuse a path with a nul ([0b8ebd8](https://github.com/vtinev/pocket-herdr/commit/0b8ebd82a8ed00343cdf5ad99dae7d064990f49d))
* **pocketd:** wait for herdr-core to take typed bytes before hanging up ([d6302a1](https://github.com/vtinev/pocket-herdr/commit/d6302a1ea737cbd8c6d276c2fce38b81ba483c30))
* **project:** keep project.info's disk work and git under one deadline ([dde49a1](https://github.com/vtinev/pocket-herdr/commit/dde49a1b0454331872db572da6f7bd24a1ea576c))
* **projects:** decode a project logo at its display size ([2914106](https://github.com/vtinev/pocket-herdr/commit/29141067c8f8a16fb245aa1fa8616e714f7a8138))
* **projects:** hide folders of removed machines, mark offline ones stale ([8e79e4b](https://github.com/vtinev/pocket-herdr/commit/8e79e4b83ecd4560160ec083ed264996fba26428))
* **projects:** keep a known logo through a failure and ask once connected ([0ef02fd](https://github.com/vtinev/pocket-herdr/commit/0ef02fdf663f84f0f23dc9361b7d4a5bf50225a8))
* **projects:** no dead end without machines, remembered folders are not stale ([3e3f313](https://github.com/vtinev/pocket-herdr/commit/3e3f3133ad435743b7fb6d4d4ef718c92e8ad7ba))
* **send:** confirm a message from the agent's log, retry without pasting twice ([f6be918](https://github.com/vtinev/pocket-herdr/commit/f6be918836d1736317605490c1d93a30c696c2d9))
* **send:** never report a line sent when its log never shows it ([0be85f7](https://github.com/vtinev/pocket-herdr/commit/0be85f73cc54bb5f301aab928e4390b427ee642e))
* **send:** never type a retried message twice, keep a refused retry unsure ([949bc02](https://github.com/vtinev/pocket-herdr/commit/949bc029cf03932c05027dfbfced465afda05d7a))
* shells never keep the app watching, stay out of projects, no launch flash ([b5e6b53](https://github.com/vtinev/pocket-herdr/commit/b5e6b53d0afb8767253d7169ce03745f83db9a26))
* **start:** list folders started from the phone first in new agent ([8fac2b5](https://github.com/vtinev/pocket-herdr/commit/8fac2b59e716c3f1899e07ec3635d3f681e6a00b))
* **terminal:** draw the terminal on an opaque dark background ([3dd07c6](https://github.com/vtinev/pocket-herdr/commit/3dd07c6e8d799df0b013e3096ac379968066204e))
* **terminal:** start clean on a new stream, pause the command panel with the link ([4345f6e](https://github.com/vtinev/pocket-herdr/commit/4345f6e7c893c1db40f900ce8823988cf7ead634))
* **theme:** terminal look is neutral grey with amber only as the accent ([c0c8c50](https://github.com/vtinev/pocket-herdr/commit/c0c8c504bf18a81aa333fec400d4f040db6d50cf))


### Performance

* **pocketd:** read only the visible screen, keep slow reads off the loop ([af4e893](https://github.com/vtinev/pocket-herdr/commit/af4e89365263024b769b717118c09d9428dad4fd))
* **pocketd:** type panel keys at once instead of after 3 s of quiet ([8950a10](https://github.com/vtinev/pocket-herdr/commit/8950a10a8bb156ee5b3de8688a2faa2e29eec0c1))

## [0.1.1](https://github.com/vtinev/pocket-herdr/compare/v0.1.0...v0.1.1) (2026-12-09)


### Fixes

* **machines:** keep the auth segment labels on one line ([fcd6526](https://github.com/vtinev/pocket-herdr/commit/fcd6526059fc38b1225834316626f8374c7e73aa))
* **machines:** reject http:// and ports in the address field ([1c94905](https://github.com/vtinev/pocket-herdr/commit/1c94905aff746fecdb562137d01f3d766f76f120))
* **ssh:** declare INTERNET so the release app can open sockets ([9bbf32f](https://github.com/vtinev/pocket-herdr/commit/9bbf32f3c9b84186a0b074ec0975c73a19f59f55))

## 0.1.0 (2026-12-09)


### Features

* **agents:** derive agents from herdr-core terminals ([0ce5501](https://github.com/vtinev/pocket-herdr/commit/0ce55015d405cafbf121d658eadc475edfae8ca8))
* **agents:** parse prompts and answer them only when unchanged ([f2a1890](https://github.com/vtinev/pocket-herdr/commit/f2a1890e03e38dac1c87403ac7ed77d5cc46eb38))
* **board:** show every agent in one sortable home list ([61b8474](https://github.com/vtinev/pocket-herdr/commit/61b8474818b2ba3fc1087a544e04e6e4ee818994))
* **chat:** show claude and codex agents as native chats ([29d6473](https://github.com/vtinev/pocket-herdr/commit/29d647306b2ca57ebbab00360ee70fa230b859c8))
* **claude:** map claude code session logs to chat events ([cdd0604](https://github.com/vtinev/pocket-herdr/commit/cdd06044aeb0111bc0f50449873ed114cfa49497))
* **codex:** map codex rollouts to chat events and page chats with ChatSource ([7efa657](https://github.com/vtinev/pocket-herdr/commit/7efa657e668387daf7274c44465ceba2fddd45f5))
* **hc:** add herdr-core socket client with events ([a6595aa](https://github.com/vtinev/pocket-herdr/commit/a6595aa7f244ab9eab80f44da28c386c508813ea))
* **machines:** add, test and save machines ([5433292](https://github.com/vtinev/pocket-herdr/commit/5433292648f2564cabbbd27e83a36144d456bea7))
* **pocketd:** serve agents and chat streams to the phone ([612221b](https://github.com/vtinev/pocket-herdr/commit/612221b5f41f138f6403a8b9e0ae7d79f3c548bc))
* **ssh:** link to machines and install pocketd from the apk ([e4c325b](https://github.com/vtinev/pocket-herdr/commit/e4c325bf200b0d8b8e8797949c73fa25c87124ad))


### Fixes

* **board:** guard every approval, share one answer guard, reconnect dropped links ([f6f03dd](https://github.com/vtinev/pocket-herdr/commit/f6f03ddb587bfb1562274af6868ce6b88e777e36))
* **pocketd:** answer each prompt once and push the prompt that is really there ([ad2ad60](https://github.com/vtinev/pocket-herdr/commit/ad2ad60fd2cb92991eace1561b716e091f028e3b))
