#!/usr/bin/env bash
# InLightBio CN deploy search_v1 - 2026-11-28
# Publishes the on-site search UI (nav magnifier + modal) and the Baidu site-verification file.
# Web-only: stages a FRESH release root = copy of the live root, then overlays 70 files from
# PR #157 / main b3120d04 (69 replaced + 1 new: content/search_index.json).
# Does not change content/weekly_deals.js, feed.xml, or sitemap.xml.
# Does not change nginx locations, SSL, ACME, or APIs. The only nginx edit is the existing
# one-line `root` switch used by prior CN deploys. Deletes nothing.
# Approved by Jing (via parent): "上". CN PR #157 merged as b3120d04.
set -euo pipefail

ASSET_PIN="${ASSET_PIN:-__ASSET_PIN__}"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net}"
URL_BASE_FMT="${URL_BASE_FMT:-https://%s/gh/jhuang7908/inlightbio-en@%s}"
OVL="deploy/overlays/search_v1"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261128_search_v1}"
TAR_NAME="overlay.tar.gz"
TAR_SHA="9256e0831a3a724bef16ea8839ef31ddc3d8bd18d757892b8bbd03a2faf87aa2"
HM_SNIPPET="hm.js?cae45cbf88c310c773dd8a37087c2f8c"
# kind|dest_rel_in_site_root|new_sha256|live_sha256_or_-|src_path_in_overlay_tar
FILES=(
"R|baidu_verify_codeva-fB644TPSdv.html|4884b270309b0b80ab8a13fdfcd691a536bef6e2f88b395621702b12153cc24a|4884b270309b0b80ab8a13fdfcd691a536bef6e2f88b395621702b12153cc24a|baidu_verify_codeva-fB644TPSdv.html"
"R|content/published.json|e5c096f1051e1cbaa6f99815b71c70d259b6726f574c16205236f6e45839f461|39f0d8128b6f9170bf0f046e33ac81106264915e7b8a3dd1f2f9529f6a60c105|content/published.json"
"N|content/search_index.json|38d9f4ef569aaa2c9b54712dd2fc7d974f859ff486a7d222079b131fe015a49b|-|content/search_index.json"
"R|index.html|a97c866f92c1d7998c0b5857c3f53c7c564b779364e00a2460fbc96673ef2210|75f38cf776848f83b5f429193dc59cb155ac3dac0830298fcb5255bc9132cfd0|index.html"
"R|pages/article/a-trap.html|3b2da60bee0ab74399a279e31000434c631eec1f9bf37685926d299c19ef0815|673f35e10cd382b4dcb742047e6cb06541037bc088142f936001e651f753765a|pages/article/a-trap.html"
"R|pages/article/c1-org-1.html|552b8fad7d6f5ff03360dca1c7be2ee6aa8847d45f68b67358b4216a9c55fe96|a191582b1900399d21a8bf761b2e8542dd4aa27aae9180fa14b5d88b7453fb39|pages/article/c1-org-1.html"
"R|pages/article/c1-org-2.html|c9dfe0d026b7b08db923ed99546ae1175cba0aa1bad8461518f394775f78a37d|72dba20f1dcb3e1339c2b87d3bceabd7e181d6f2df924072b4dee3580a3aa9e9|pages/article/c1-org-2.html"
"R|pages/article/c1-org-3.html|503e8f36c3127074f20eb8f25b28baa89ba119474b1e3ff0abc39da72fd520aa|d69b7edb7ac30de7e26e02ee0f8598bb70c0ea825de840dee3d63cece197b3fe|pages/article/c1-org-3.html"
"R|pages/article/c1-org-4.html|0b9b0feffa2b6ac9c8947addc22d4fd7248c1cc36053865537b0ead505d35eb4|1249e3db5500a6910be687fb529fedecf135650cc73185a7af6e14007f03cf7f|pages/article/c1-org-4.html"
"R|pages/article/c1-org-5.html|ee208404bfbdbbe6fd6373641c7ced841c370fc050a2bcd0cb3481ed811e45df|0d5087869383f867d47d640f18b12b66017d8ba9adc66b3513414e8a312a479b|pages/article/c1-org-5.html"
"R|pages/article/c2-ai-1.html|0b80ea601af21b220fbf5e33a24e640a8e319500a8d30b1fe02997bec307653e|28025b6640c026bf1a5f09bcc7a104342628ec61054fc6a7fc774e129470f7b8|pages/article/c2-ai-1.html"
"R|pages/article/c2-ai-2.html|430e6ded5783df145f496f98aad06c791ae4259f8b02c92fa48ac225eed4efb3|7faffbce3d4df25297f2dee2d874b96121137a2670e1c69f757ba944a9b57f00|pages/article/c2-ai-2.html"
"R|pages/article/c2-ai-4.html|468c47d95b4f8fb7728251ba6afa1ada54e21e5543f37d479d82f2c46532e746|ece284fb9d87b4354a535aaeeffaeaf7aa34b94392f615d1fc6d9c0de7ec9b25|pages/article/c2-ai-4.html"
"R|pages/article/c2-ai-5.html|f9b7189e7b3023b926a2fcdd835a5be4c43cb72601784b15b4be46a5d8c545ac|53ad657a0c305c5896d8ce10e5412a9af70fe6dda3238ce1b25e9c7f6554c626|pages/article/c2-ai-5.html"
"R|pages/article/c3-io-2.html|9cbf3a0f81bdaa48565f3f38e043269d7961a5626605d453f3569a2deff4cc1e|90750c68d5f7e2d55df0277a1d0501a8d113bd34acf3eb1bf49e29b5b6836e16|pages/article/c3-io-2.html"
"R|pages/article/c3-io-4.html|d5f9bacb4ff844e2767b925451ee82df39ba0ee902984d760b57321fb2ff4e04|695ac33bc25244615d675ee61d322ab87e7068d4d6ba12a561b809ffb91b9b59|pages/article/c3-io-4.html"
"R|pages/article/c3-io-5.html|6c116817ce8fbffc454f856795c731074541d1be847932cf49777521e3389630|e942c618ca649683387a7034c61df1a80b26e0c6c64ec99ef62e0d998f74d1cc|pages/article/c3-io-5.html"
"R|pages/article/c4-ai-5.html|ed02e8625aedae437e7d23bf105c1552e1ac43e28edfe2496262c7b09e249a13|19845b9a44ec94b50a2d1c8485fba2903e60fcae86de11a810481616c5664178|pages/article/c4-ai-5.html"
"R|pages/article/c4-ai-6.html|5668da3546008962bc9fdc78b00fdd79041f70c736d12f869e7272f77ea27460|da3711f1f4392c0fe975a774eff811129d1e42046957f85c4f1e56f2388cbe0c|pages/article/c4-ai-6.html"
"R|pages/article/c4-ai-8.html|315f1ddfebbcf1a1a96697b5fa4a09d07a946a6776d84276a9b0a7cdaecc7c81|1de3cddda347752982c9a73cf269a3ec866c0857e01202ae0594268b4d8eadf3|pages/article/c4-ai-8.html"
"R|pages/article/c4-ai-9.html|45b1483675874b717609b4ca0c7a3713e0f63f1d27e72a51198eaf1cdb789ab7|80c0ca5d5172cd3f3a7ed5e29e804c47d503b6ee38da5cfe8aa95e6f2b51f0ee|pages/article/c4-ai-9.html"
"R|pages/article/c5-am-2.html|d1e9161b14abbf95a875f51c65c2053aa3c0b27b8cdc3eb7f4f6c78430ad3a4c|aa7cb00e66e10de33485bdce6e4f82d6cf2a00234d7c4c6ab955523cbad246e7|pages/article/c5-am-2.html"
"R|pages/article/c5-am-5.html|bb53aac154b15861cab6345aec6a05445b6b28a4844aeb4c13f05710dfea0bfc|764cf82919930114254d3dbe5a76ab130c7b59ff9aa0735ca8eb555869ec7052|pages/article/c5-am-5.html"
"R|pages/article/c5-am-7.html|9f424b1b3d8c87c09b92a36a53949fbc83427687d1f83608c98135e900c16caa|ffad649196829a603af45ae298a68a002e2a7af3c4184fd426ce7f352a972d6d|pages/article/c5-am-7.html"
"R|pages/article/c5-am-8.html|a2a484ea1180be613e0c684372260e6b4892485c00b5feb0fe1f6f88be811b10|6b3ba1134d3f0650e273170fc1ba0b5931062d37a9730fcc5878da07220cfe98|pages/article/c5-am-8.html"
"R|pages/article/c5-am-9.html|adc14de5a8d5707eb056f8f4d37dd90bc5eb0d6fa76b8b97760a70f3c296db9a|7f72ee1c086121ef415a527a48139a9643caa8ebb7407c8c58acbea3584c5e59|pages/article/c5-am-9.html"
"R|pages/article/c6-ab-4.html|2016a7c2a86d3e5402d8de7ac7a1904ae36c42bbb81da0ad7df0240231b674ac|9a43cc0f498b3909e4e893c7252740f27a8325ba9526f7836a2556840ecb57de|pages/article/c6-ab-4.html"
"R|pages/article/c6-ab-5.html|4f5b4b24f55876b3daea325dff26943e5ea9b98561c94e15b51a961263874a5a|2ddd639c8298a3ae295f70f7c0ea3b738bd5ed4e339a1484d127aca0c9112f03|pages/article/c6-ab-5.html"
"R|pages/article/c6-ab-6.html|c5ec8a0c22ab96fbb9c47e04cf466607de0876162a36d013c3edab6df695944b|7184961d61122d7ba253766b80a2ca823f5c4b6dea61b7b56bb45787a8af5189|pages/article/c6-ab-6.html"
"R|pages/article/c6-ab-7.html|8b06e328a9167bed0bed992c5f98ff54272eea4b19929f6f5598408e5f305086|a4c20709844ccaca565a28f1ea414dcf1bf88f11d72ca933ae0b74efda1959e4|pages/article/c6-ab-7.html"
"R|pages/article/c6-ab-8.html|77bbbe8b95eb9b3a20d61d08dbdcc3139db17300f9b2b56e0277da528f0738aa|a9e312f32d272ca51c72f7c727bae951498a93d0a64e83180e2f2555a73bfe0a|pages/article/c6-ab-8.html"
"R|pages/article/c6-ab-9.html|12c3541dcb6879836be0ff69236affddeb143d2502804cc4b4e3e5d1ba635347|713adc9beb868835112ee210c07c046c8125c922360b3e7c42884c07e296d048|pages/article/c6-ab-9.html"
"R|pages/article/c7-cell-2.html|d4033e794a495d14f829968e8f6941ae31d6b36030be64ac0a34ddd716075de7|61a1ff1a8922f71b36ba5896ef63f07c0225fff6398aa3b1edce7a215a7bab61|pages/article/c7-cell-2.html"
"R|pages/article/c8-vac-2.html|a05e1749529200240878c36eeb92db7bc19548ecb0bac410a219dd1d144b2c07|b4553c0a03655ba999aaf0390fb63922c8ad849abb1a6a5ec460755edd4d67db|pages/article/c8-vac-2.html"
"R|pages/article/c8-vac-3.html|14b9dbffdde03027ff58a58e2bcfecca6943fcd0fdef4cc86c54f51e92e9e23c|0fb04c27799bb1740b3d0aa99c3e9a49b619d9b7b6ad738dc819ad00f28929f5|pages/article/c8-vac-3.html"
"R|pages/article/c8-vac-4.html|4f6547592c6b30fc98d255b27d87666630a60ca839d39020993f4bc8a43a832f|896062e7d2dc9685c281b8c45c18c6a6588a7be78f5fec0a341adcfba17e5b84|pages/article/c8-vac-4.html"
"R|pages/article/c9-rna-10.html|b892df9a761cbba616dc73709399f45e5f05582ab95b2ccca0a14f842da3d53a|a033f2e412ae405f205705bff78d593038d1026edf1c4f87b72b711ca138658c|pages/article/c9-rna-10.html"
"R|pages/article/c9-rna-5.html|458ea6cc9583b6ab4cf96a09f8136d10a3ff5a8b5d1c312fb92595f725ef3b62|fac36468008750556d9da8eda943df9697c8f9c5692d13d13b29e8edbcc26072|pages/article/c9-rna-5.html"
"R|pages/article/c9-rna-7.html|103b363f89939d3d5bfd6b479d2b0acd71c26ff4b6f8e8498e6d61cd262bdace|5b1dc4a6567917b8132809403fbff4a61a6df8bb617060de50f74c0ff87595fd|pages/article/c9-rna-7.html"
"R|pages/article/c9-rna-8.html|352692aa32d3a03a530977b5810d39cb79cb1fc6054f702c5406288dc99e1dea|b628b7a8b0813f919ad485b53e87c7fcecf618be2c91ad3bcbf19fdce85373de|pages/article/c9-rna-8.html"
"R|pages/article/c9-rna-9.html|b058db5faed95a29019666812fe99e621d7760cc4cc943dcd345554ede61de61|2578cee491890bc704ee7efb0d56193da9a3b07e501aaf0634cf6f889d5dcb6f|pages/article/c9-rna-9.html"
"R|pages/article/w-20261013-ba52ceae64.html|cc17009197c6330410e208ec604d84c47537624601a5bf62515889e3c25555fc|200d8f0967343782d3510859ccab3910fe75d5c3cd7ab751dceae71a530595df|pages/article/w-20261013-ba52ceae64.html"
"R|pages/article/w-20261017-1ac6d48454.html|f37b20aca7df2f70245bf6c59ed8b57b043cac9940fba0b54961c0a27dd933ce|8d40544797a07b8782e962a8ac4b901183fec67fdb4ce2edba8c9fe78e94f96c|pages/article/w-20261017-1ac6d48454.html"
"R|pages/article/w-20261020-71c84a91b0.html|59b5ad913983c6570f167350b53920e59353674d6c8166eb22acc12228e56d54|c2752e2160412d70e3b0a5e457c591581808a88be95bad86fce1db0418874863|pages/article/w-20261020-71c84a91b0.html"
"R|pages/article/w-20261023-931cbfb61c.html|8827207679a86412956f9a9e617d0104107c846cd1973dcbb85eb5471e74e77a|de0e4ae7e6bdfcf17364273fca6cef4f9b388c60a174d3b8ddebaec2124a43ea|pages/article/w-20261023-931cbfb61c.html"
"R|pages/article/w-20261024-ada755ff66.html|c32ff40a1970609498640e3d6382c3d8c903876aac813bf1c025b4416c7eb888|328f519e9be4998011af1fcb9a72d7f170e47c9654e0b9e3e7fe3cc02f8c9a8d|pages/article/w-20261024-ada755ff66.html"
"R|pages/article/w-20261024-d4c9cfce14.html|da8c9b721da6e272292f7e2197ddcda9a3eb37d47efe25211e7c583884d349ca|d5627272057d4d1fbe082da06053352989c6291f26199a87079d77d0630312cf|pages/article/w-20261024-d4c9cfce14.html"
"R|pages/article/w-20261101-1c5f069a6d.html|070516c073b462be21e45a877fed41eaeb353f89eb685c1552202872787c51a5|e55b35c264ab71199f67fc1763f5757b35b2d67b84783ff377a4120f4f7f0abd|pages/article/w-20261101-1c5f069a6d.html"
"R|pages/article/w-20261101-3c6a758ae8.html|64d8080fe1447091e092d4342abea725cc6fa8b9ad58911bd19abc6935ad42cf|447b4c0e2caf759f1981e2a8ea5c682761e36048067c6f7644439f8827db0b6e|pages/article/w-20261101-3c6a758ae8.html"
"R|pages/article/w-20261101-a349af477f.html|de4b0bd75bba50b95d9e709eb5d6bb3012b064cdef027131a5c686ca69720bee|99b10698baf4f60bf597d5e547addcbf5782a6006272c62cfd8ba6ba919ee533|pages/article/w-20261101-a349af477f.html"
"R|pages/article/w-20261101-bd15c9202b.html|f81720c8e5117a5ca8a8f03c7e91dd3b4aea384b7be1652bf1fb1e9d0fd76dc0|364b8b67541b5fbb3988815a6ce6b77205ebb9c00ec7bc26af15cd3b9dc8f27b|pages/article/w-20261101-bd15c9202b.html"
"R|pages/article/w-20261108-a623c210f3.html|18edf1706cba1a423e1b24ecf564633999e931bd17dc2f080f8d465d9a37ffbe|63aefbc3096b06cd712a12f5c4348899534095e509207a988e8e705a2d40bd8d|pages/article/w-20261108-a623c210f3.html"
"R|pages/article/w-20261108-d23fd0c6d2.html|7e91d495214aa70c410cf4cb3ce0f8fb2c8076a1df9220b113745ea2d87b9726|3deb2c911945b0a253238da12834372e51040e6953e1be233872df8566318016|pages/article/w-20261108-d23fd0c6d2.html"
"R|pages/article/w-20261108-dde149ab25.html|5b93f8077fe1dc4a91630643f58bd2b9ac3758664e12660a150e717344f59a02|3e3d8b592a7504d6036cfb1e6be80ea3126a2a469b11b7e0b4b5a2f246243cba|pages/article/w-20261108-dde149ab25.html"
"R|pages/article/w-20261108-ed9af1abc2.html|a677bceafc5493bc673078ed8aed46e01baaff9c185f38b9ed997c51fe1334a5|7c78106a0bda9174a897cfe4dc447b04e19820f9a723471633208f5e68e70f44|pages/article/w-20261108-ed9af1abc2.html"
"R|pages/article/w-20261108-ff5a8f6e39.html|a4e9150e0f8cc07301aaacd3fb164ec97ee2214b14641baf5bef39a937d43742|47204f815794a2306e5e853d7bbdba509a028fac763c6cd166485fee0feea72a|pages/article/w-20261108-ff5a8f6e39.html"
"R|pages/article/w-20261115-741e920eae.html|2b21e4bf1fc3b0a883d205b56c21a9577f87beb753c5a233ca92e307f78fdb01|7033fa776a4541867014abeab9c49d6dd9f0f9550f24d0086f5234df8f1d0a3d|pages/article/w-20261115-741e920eae.html"
"R|pages/article/w-20261115-96b394a9f8.html|a3cb5b9bf6ce51f49f3690b90f63ad1bbcec013c0dbfa915cdf161962caa264f|7c2b7c3703ad3d5f705eea75246bc26435b659754222ae0058104600f3a1ab39|pages/article/w-20261115-96b394a9f8.html"
"R|pages/article/w-20261123-41957df407.html|3c9048c012dcafb54f443218dc9b2e23b9fd6a5e0cd09e80e242704c54e6b484|02f59125c8888c3e5408571a96428e92ac94c7695d8032282ea27fa0d32cc210|pages/article/w-20261123-41957df407.html"
"R|pages/article/w-20261123-5cba2d70c7.html|a0e8639a36595f2e7be7ef43b3a51404f120689ad28b43fe04d45b9cd6e7c6a0|abb159670d157e85a7c89bb0f7c71afd6348e0a745955c18680d75e4efa6464a|pages/article/w-20261123-5cba2d70c7.html"
"R|pages/article/w-20261123-6e7db8c70f.html|72f6b84df94eda22b96cc3831e16930052f276bd3ae2533d1fc20c9545087c8a|5848bee591e75f64c68a19ed479db4fdcd795a01c9ddbf916f8711f283c64218|pages/article/w-20261123-6e7db8c70f.html"
"R|pages/article/w-20261123-c5736475d3.html|060fdf2e1d34c9545f54ee0a50ece340743d6e2a1f791669422bd17c946f6f73|e1ea44c8fb5d479ebb0e99b8af810feba4dbe5ba1e564b273cafcaca2382bc47|pages/article/w-20261123-c5736475d3.html"
"R|pages/article/w-20261123-d7402cc91c.html|d51fc704d75f8f9e2d9da7604f146bd3dc5e6a4917a3acb3fd68eaddd03296b6|18a8e1ec3dd06650e639bcf09a1c2dadb80110187162c449d55dfef577f4130f|pages/article/w-20261123-d7402cc91c.html"
"R|pages/article/w-20261123-f63005a397.html|19a4614a2eff375c600c5c82330c87bb421ec257f54e868f02aba94688f54bd2|4180f10e496cf762cbe1e782b1d2bfd698c5fede6ac54fa32881203d6892e00e|pages/article/w-20261123-f63005a397.html"
"R|pages/article/w-20261123-fe93adb730.html|dec900b52c647f1b733eea27a5536f8257271ab7294a30e1a47abdc1aabeb814|939cc0e0fa8479644d4cbb00b1ef253a91e849b39773c9de240953b05038e453|pages/article/w-20261123-fe93adb730.html"
"R|pages/article/w-cartreg.html|e9c9ae8923d799edeb86fadf6ef94e6d05a12d14ac78bafea8264014ab253ad9|10a4f401f84f64c504421611497c9e28538590380af714abf98ae641e9794760|pages/article/w-cartreg.html"
"R|pages/article/w-il15.html|5c6526784c4bba597a523c6764f4b5cc887a4d9b5f7af3f42d25df76328c5201|7ef78bdcf28537472abf8daaea3c44ea8ca2a1b14b66759924659389cb9c0eda|pages/article/w-il15.html"
"R|pages/article/w-medgemma.html|74b7fe9f3ef2ab4115138ab81856893b530d3584100b512d1a7dbd43b576d8ef|c50b4385a6ee9331817e753c64f6e9353bceaa751eec9c507f0d5499cb635899|pages/article/w-medgemma.html"
"R|pages/article/w-tem1657.html|f682f141941a93be8b658103f53b0b71c679aab7e1047f553e22b516020d79d9|4fad107ffac04d24f4f53dee6801e8dfb673da3073e22995efbe66283533328e|pages/article/w-tem1657.html"
"R|site.css|a40239267189bf6300f8679fcd4e98572d4be03c97c36aa2d1fc58acb96d56f2|3fa7aa76b1e7e8224d8dbd017b0ad1395d5ed1ffb108d1190c9335e0bd93a0d9|site.css"
)
NFILES=${#FILES[@]}
# canaries that must stay byte-identical: path|sha256
CANARIES=(
"content/weekly_deals.js|2e76ec96376ae45862057b8f5e66943e987580a257bc0ed57318275a3b5c5557"
"feed.xml|a9ed23e1d035cf0a516cde094420f82687d35cfbb9d5d37896598ad72fc05be0"
"sitemap.xml|da8f0b54e0f915cc13c642fe95d07da154e266b0e883d6fd23d36469a83e39bb"
"content/talent/jobs_public.json|1f7e1158d44299cf58f85ee57d3763fafd7da4a307bc43ee7c3a97af4020249b"
"assets/fonts/fonts.css|8228afd6527ba54591634f39ca6bfe8cb867ad88882da7a95d5da917d85aec60"
"pages/article/us-coins-biotech-outbound-rule.html|807b74fcb8186603b16133175aea9ba2d679aff31fdcbb124be449b2fefd66f5"
"pages/article/deals-weekly-20261128.html|67db0658ba55c0ee6120fd37494132d96ce19b8c9e89d2b1ada16046f44826ce"
"pages/newco-report.html|bb5db479ea7d7eac62290d0dbf0180d8308b0580fc7f4328abb71baea7dac49c"
"theramab/index.html|4ecea8c1646d846195c7c11ebf003e3b1956a68bf29dd1676fcba3c5e90692d5"
"therasik/index.html|5013812fe0e5474bf1c4712fd57e9b00425305c93cb45da4a9f34bfe7078f35d"
)
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
NEW_REL_DIR="${NEW_REL_DIR:-/www/wwwroot/inlightbio_cn_rel_20261128_b3120d04_search_v1}"
BACKUP_BASE="${BACKUP_BASE:-/root/inlight_backups_20261128_search_v1}"
LOG="${LOG:-/var/log/inlightbio_cn_deploy_20261128_search_v1.log}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
ALLOW_NON_ROOT="${ALLOW_NON_ROOT:-}"
# Optional local tarball (Workbench upload). When set and sha matches, jsDelivr is skipped.
LOCAL_TAR="${LOCAL_TAR:-}"

curl_resolve=(); [[ -n "${CURL_RESOLVE:-}" ]] && curl_resolve=(--resolve "$CURL_RESOLVE")
TS=$(date '+%Y%m%d_%H%M%S')
CURRENT_ROOT=""; BACKUP_CONF=""; WEB_TOUCHED=0
summary() { echo "$1 NEW_ROOT=$NEW_REL_DIR OLD_ROOT=${CURRENT_ROOT:-?} VHOST_BACKUP=${BACKUP_CONF:-none} LOG=$LOG"; }
abort() { echo "ERR: $1" | tee -a "$LOG"; summary "FAIL_$2_NOCHANGE" | tee -a "$LOG"; exit 1; }

TMPD=$(mktemp -d); trap 'rm -rf "$TMPD"' EXIT
sha() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
park() { local src="$1" name="$2" dst; mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"; dst="$BACKUP_BASE/$name"; [[ -e "$dst" ]] && dst="$dst.$TS"; [[ -e "$dst" ]] && dst="$dst.$$"; mv "$src" "$dst" && echo "$dst"; }

echo "START search_v1 $TS pin=$ASSET_PIN (69 replaced + 1 new; weekly_deals/feed/sitemap untouched; nginx locations untouched)" | tee -a "$LOG"
[[ $EUID -eq 0 || "$ALLOW_NON_ROOT" == "1" ]] || abort "must run as root" ROOT
[[ -f "$VHOST_CONF" ]] || abort "vhost missing" VHOST
command -v python3 >/dev/null || abort "python3 missing" PYTHON
NT=$(nginx -t 2>&1); NRC=$?
if [[ $NRC -ne 0 ]]; then echo "$NT"; abort "nginx -t fails before any change" PRE_NGINX; fi
echo "PRE_NGINX_T_OK" | tee -a "$LOG"

CURRENT_ROOT=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';')
[[ -n "$CURRENT_ROOT" && -d "$CURRENT_ROOT" ]] || abort "cannot detect live root from $VHOST_CONF ($CURRENT_ROOT)" LIVEROOT
NROOTS=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | awk '{print $2}' | tr -d ';' | sort -u | wc -l)
[[ "$NROOTS" == "1" ]] || abort "vhost has $NROOTS distinct root values; expected 1" LIVEROOT
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  if [[ "$kind" == "R" ]]; then
    [[ "$(sha "$CURRENT_ROOT/$dest")" == "$lsha" ]] || abort "live $dest is not the expected $lsha" DRIFT
  else
    [[ ! -e "$CURRENT_ROOT/$dest" ]] || abort "live already has $dest; refusing to overwrite" DRIFT
  fi
done
for c in "${CANARIES[@]}"; do IFS='|' read -r p s <<< "$c"; [[ "$(sha "$CURRENT_ROOT/$p")" == "$s" ]] || abort "live $p drifted" DRIFT; done
[[ ! -e "$NEW_REL_DIR" ]] || abort "new root $NEW_REL_DIR already exists; refusing to reuse/overwrite (set NEW_REL_DIR to a new name)" NEWROOT_EXISTS
grep -qF "$NEW_REL_DIR" "$VHOST_CONF" && abort "vhost already references the new root" NEWROOT_EXISTS
mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  [[ "$kind" == "R" ]] && { cp -a "$CURRENT_ROOT/$dest" "$BACKUP_BASE/$(echo "$dest" | tr '/' '_').live.$lsha.$TS" || abort "backup of live $dest failed" BACKUP; }
done
echo "PRE_OK OLD_ROOT=$CURRENT_ROOT BACKUP_BASE=$BACKUP_BASE" | tee -a "$LOG"

fetch_tar() {
  local rel="$OVL/$TAR_NAME" exp="$TAR_SHA" dest="$CACHE_DIR/$TAR_NAME" part="$CACHE_DIR/$TAR_NAME.part" host url round
  mkdir -p "$CACHE_DIR"
  if [[ -n "$LOCAL_TAR" ]]; then
    [[ -f "$LOCAL_TAR" ]] || abort "LOCAL_TAR not a file: $LOCAL_TAR" DOWNLOAD
    if [[ "$(sha "$LOCAL_TAR")" == "$exp" ]]; then
      cp -a "$LOCAL_TAR" "$dest"
      echo "LOCAL_TAR_OK $LOCAL_TAR" | tee -a "$LOG"
      return 0
    fi
    abort "LOCAL_TAR sha mismatch: $(sha "$LOCAL_TAR") != $exp" DOWNLOAD
  fi
  if [[ "$(sha "$dest")" == "$exp" ]]; then echo "CACHED $rel" | tee -a "$LOG"; return 0; fi
  [[ -n "$ASSET_PIN" && "$ASSET_PIN" != "__ASSET_PIN__" ]] || abort "ASSET_PIN is not set (and no LOCAL_TAR)" PIN
  IFS=' ' read -r -a MIRROR_ARR <<< "$MIRRORS"
  for round in 1 2 3; do
    for host in "${MIRROR_ARR[@]}"; do
      url="$(printf "$URL_BASE_FMT" "$host" "$ASSET_PIN")/$rel"; rm -f "$part"
      if curl --retry 3 --retry-delay 2 --connect-timeout 10 --max-time 180 -fsSL "$url" -o "$part"; then
        if [[ "$(sha "$part")" == "$exp" ]]; then mv -f "$part" "$dest"; echo "GOT $rel mirror=$host" | tee -a "$LOG"; return 0; fi
        echo "WARN: sha256 mismatch from $host for $rel (round $round)" | tee -a "$LOG"
      else echo "WARN: curl failed $host for $rel (round $round)" | tee -a "$LOG"; fi
      rm -f "$part"
    done
    sleep 5
  done
  return 1
}

fetch_tar || abort "download failed: $OVL/$TAR_NAME" DOWNLOAD
echo "DOWNLOAD_OK tar=$TAR_SHA" | tee -a "$LOG"

rm -rf "$CACHE_DIR/files"
mkdir -p "$CACHE_DIR/files"
tar -xzf "$CACHE_DIR/$TAR_NAME" -C "$CACHE_DIR/files" || abort "tar extract failed" DOWNLOAD
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  [[ "$(sha "$CACHE_DIR/files/$src")" == "$nsha" ]] || abort "extracted $src sha mismatch" DOWNLOAD
done
echo "EXTRACT_OK n=$NFILES" | tee -a "$LOG"

cp -a "$CURRENT_ROOT" "$NEW_REL_DIR" || abort "copy web root failed" COPY
if [[ -e "$NEW_REL_DIR/rollback.sh" ]]; then P=$(park "$NEW_REL_DIR/rollback.sh" "rollback.sh.inherited_from_$(basename "$CURRENT_ROOT").disabled") && chmod 600 "$P" && echo "INHERITED_ROLLBACK_PARKED $P" | tee -a "$LOG"; fi
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  T="$NEW_REL_DIR/$dest"
  if [[ "$kind" == "R" ]]; then
    [[ "$(sha "$T")" == "$lsha" ]] || abort "copied $dest is not the known live version" STAGE
    ref="$CURRENT_ROOT/$dest"
  else
    mkdir -p "$(dirname "$T")"
    # Do not use `ls | head` here: with pipefail it exits 141 when the directory has >1 file.
    if [[ -f "$CURRENT_ROOT/content/published.json" ]]; then
      ref="$CURRENT_ROOT/content/published.json"
    else
      ref="$CURRENT_ROOT/index.html"
    fi
  fi
  cp "$CACHE_DIR/files/$src" "$TMPD/f" || abort "stage copy $src failed" INSTALL
  chown --reference="$ref" "$TMPD/f" 2>/dev/null || true
  chmod --reference="$ref" "$TMPD/f" 2>/dev/null || chmod 644 "$TMPD/f"
  cat "$TMPD/f" > "$T" || abort "install $dest failed" INSTALL
  [[ "$(sha "$T")" == "$nsha" ]] || abort "staged $dest sha mismatch" STAGE
done

EXPECT_NEW=""
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest _ _ _ <<< "$e"
  if [[ "$kind" == "N" ]]; then
    EXPECT_NEW="${EXPECT_NEW}${dest},"
  fi
done
python3 - "$CURRENT_ROOT" "$NEW_REL_DIR" "$EXPECT_NEW" <<'PY' || abort "new root differs from live root beyond the overlay" STAGE_DIFF
import os, sys
old, new, exp = sys.argv[1], sys.argv[2], set(x for x in sys.argv[3].split(',') if x)
def walk(base):
    out=set()
    for root, dirs, files in os.walk(base):
        for fn in files:
            out.add(os.path.relpath(os.path.join(root, fn), base))
    return out
old_set, new_set = walk(old), walk(new)
unexpected=[]
for rel in sorted(new_set-old_set):
    if rel == 'rollback.sh' or rel in exp: continue
    unexpected.append('extra '+rel)
for rel in sorted(exp-(new_set-old_set)): unexpected.append('absent '+rel)
for rel in sorted(old_set-new_set):
    if rel == 'rollback.sh': continue
    unexpected.append('missing '+rel)
if unexpected:
    sys.stderr.write('UNEXPECTED:\n'+'\n'.join(unexpected[:20])+'\n'); sys.exit(1)
sys.exit(0)
PY

I="$NEW_REL_DIR/index.html"
for pat in 'id="navsearch"' 'id="srch"' 'function srchIndex' 'function openSearch' "$HM_SNIPPET" 'assets/fonts/fonts.css' 'id="homefeed"' 'id="week-feature-deals"' 'us-coins-biotech-outbound-rule.html'; do
  grep -qF "$pat" "$I" || abort "staged homepage missing: $pat" STAGE
done
grep -qE 'preview-ribbon|此页为未上线预览|勿合并' "$I" && abort "preview text in staged homepage" STAGE
grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && abort "staged homepage still references Google Fonts" STAGE
grep -qF '.srch' "$NEW_REL_DIR/site.css" || abort "staged site.css missing .srch" STAGE
grep -qF 'navsearch' "$NEW_REL_DIR/site.css" || abort "staged site.css missing navsearch" STAGE
python3 - "$NEW_REL_DIR/content/search_index.json" <<'PY' || abort "staged search_index.json invalid" STAGE
import json, sys
from pathlib import Path
idx=json.loads(Path(sys.argv[1]).read_text())
ids={a.get('id') for a in idx.get('articles') or []}
if idx.get('count')!=67 or len(idx.get('articles') or [])!=67:
    sys.stderr.write('bad count\n'); sys.exit(1)
for need in ('us-coins-biotech-outbound-rule','deals-weekly-20261128'):
    if need not in ids:
        sys.stderr.write('missing '+need+'\n'); sys.exit(1)
sys.exit(0)
PY
BV="$NEW_REL_DIR/baidu_verify_codeva-fB644TPSdv.html"
[[ "$(sha "$BV")" == "4884b270309b0b80ab8a13fdfcd691a536bef6e2f88b395621702b12153cc24a" ]] || abort "baidu verify sha mismatch" STAGE
[[ "$(wc -c < "$BV" | tr -d ' ')" == "32" ]] || abort "baidu verify is not 32 bytes" STAGE
# every overlaid article page keeps hm.js + search UI
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  case "$dest" in
    pages/article/*.html)
      grep -qF "$HM_SNIPPET" "$NEW_REL_DIR/$dest" || abort "staged $dest missing hm.js" STAGE
      grep -qF 'id="navsearch"' "$NEW_REL_DIR/$dest" || abort "staged $dest missing navsearch" STAGE
      grep -qF 'content/search_index.json?v=850c4ec495' "$NEW_REL_DIR/$dest" || abort "staged $dest missing versioned search index url" STAGE
      ;;
  esac
done
for c in "${CANARIES[@]}"; do IFS='|' read -r p s <<< "$c"; [[ "$(sha "$NEW_REL_DIR/$p")" == "$s" ]] || abort "$p changed in staged root" STAGE; done
echo "STAGE_OK" | tee -a "$LOG"

BACKUP_CONF="${VHOST_CONF}.bak.search_v1.$TS"
[[ -e "$BACKUP_CONF" ]] && { BACKUP_CONF=""; abort "vhost backup name exists" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_CONF" || { BACKUP_CONF=""; abort "vhost backup failed" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_BASE/inlightbio.cn.conf.bak.search_v1.$TS" || abort "second vhost backup failed" BACKUP
cat > "$NEW_REL_DIR/rollback.sh" <<RB
#!/usr/bin/env bash
# Roll back 2026-11-28 search_v1 deploy: web root -> $CURRENT_ROOT. Deletes nothing.
set -uo pipefail
TS=\$(date +%Y%m%d_%H%M%S); V="$VHOST_CONF"
cp -a "\$V" "$BACKUP_BASE/inlightbio.cn.conf.before_rollback.\$TS"
sed -i -E "s#^([[:space:]]*root[[:space:]]+)$NEW_REL_DIR;#\\\\1$CURRENT_ROOT;#" "\$V"
grep -qE "^[[:space:]]*root[[:space:]]+$CURRENT_ROOT;" "\$V" && ! grep -qF "$NEW_REL_DIR" "\$V" || { cp -a "$BACKUP_CONF" "\$V"; echo "vhost restored from backup $BACKUP_CONF"; }
NT=\$(nginx -t 2>&1); RC=\$?; echo "\$NT"
if [[ \$RC -ne 0 ]]; then cp -a "$BACKUP_CONF" "\$V"; NT=\$(nginx -t 2>&1); RC=\$?; echo "retry after full backup restore:"; echo "\$NT"; fi
[[ \$RC -eq 0 ]] || { echo ROLLBACK_FAIL_NGINX_T; exit 1; }
nginx -s reload || { echo ROLLBACK_FAIL_NGINX_RELOAD; exit 1; }
echo "ROLLBACK_OK root -> $CURRENT_ROOT"
RB
chmod 700 "$NEW_REL_DIR/rollback.sh"
[[ "$ALLOW_NON_ROOT" == "1" ]] || chown root:root "$NEW_REL_DIR/rollback.sh"
cp -a "$NEW_REL_DIR/rollback.sh" "$BACKUP_BASE/rollback_search_v1.sh"
echo "BACKUP_OK VHOST_BACKUP=$BACKUP_CONF ROLLBACK=$NEW_REL_DIR/rollback.sh" | tee -a "$LOG"

web_restore() {
  cp -a "$BACKUP_CONF" "$VHOST_CONF"
  local nt rc; nt=$(nginx -t 2>&1); rc=$?; echo "$nt" | tee -a "$LOG"
  if [[ $rc -eq 0 ]]; then nginx -s reload >>"$LOG" 2>&1; echo "RESTORE_NGINX_T_OK" | tee -a "$LOG"; else echo "RESTORE_NGINX_T_FAIL" | tee -a "$LOG"; fi
}
fail_restored() { echo "ERR: $1" | tee -a "$LOG"; [[ "$WEB_TOUCHED" == "1" ]] && web_restore; summary "FAIL_$2_RESTORED" | tee -a "$LOG"; exit 1; }

WEB_TOUCHED=1
sed -i -E "s#^([[:space:]]*root[[:space:]]+)${CURRENT_ROOT};#\\1${NEW_REL_DIR};#" "$VHOST_CONF"
[[ $(grep -cE "^[[:space:]]*root[[:space:]]+${NEW_REL_DIR};" "$VHOST_CONF") -ge 1 ]] || fail_restored "root switch failed" ROOT_SWITCH
grep -qE "^[[:space:]]*root[[:space:]]+${CURRENT_ROOT};" "$VHOST_CONF" && fail_restored "old root still referenced after switch" ROOT_SWITCH
NT=$(nginx -t 2>&1); NRC=$?; echo "$NT" >>"$LOG"
[[ $NRC -eq 0 ]] || { echo "$NT"; fail_restored "nginx -t failed" NGINX_TEST; }
echo "NGINX_T_OK" | tee -a "$LOG"
nginx -s reload >>"$LOG" 2>&1 || fail_restored "nginx reload failed" NGINX_RELOAD
sleep 1

VT="$TMPD/v.bin"
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  path="$dest"; [[ "$dest" == "index.html" ]] && path=""
  ok=0; C=000
  for i in 1 2 3 4 5; do
    C=$(curl -s --retry 3 --retry-delay 2 "${curl_resolve[@]}" -o "$VT" -w '%{http_code}' "$SITE_ORIGIN/$path" || true)
    [[ "$C" == "200" && "$(sha "$VT")" == "$nsha" ]] && { ok=1; break; }; sleep 2
  done
  [[ "$ok" == "1" ]] || fail_restored "live /$path HTTP $C sha $(sha "$VT") is not the new file" VERIFY_FILE
done
echo "VERIFY_FILES_OK n=$NFILES" | tee -a "$LOG"
grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && fail_restored "homepage references Google Fonts" VERIFY_NO_GOOGLE_FONTS
for c in "${CANARIES[@]}"; do
  IFS='|' read -r p s <<< "$c"
  C=$(curl -s --retry 3 -o "$TMPD/c" -w '%{http_code}' "${curl_resolve[@]}" "$SITE_ORIGIN/$p" || true)
  [[ "$C" == "200" && "$(sha "$TMPD/c")" == "$s" ]] || fail_restored "$p HTTP $C or sha changed" VERIFY_CANARY
done
echo "VERIFY_CANARIES_OK" | tee -a "$LOG"
summary "DEPLOY_OK" | tee -a "$LOG"
exit 0
