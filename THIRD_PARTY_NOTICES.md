# Third-Party Open-Source Notices

QuantEnc is licensed under the **GNU General Public License v3.0 (GPL-3.0)**.
Binary distributions of QuantEnc bundle or invoke the following third-party open-source components, each governed by its respective license below.

---

## 1. `age` (`age`, `age-keygen`, `age-inspect`, `age-plugin-batchpass`)
- **Upstream:** https://github.com/FiloSottile/age
- **Copyright:** Copyright (c) 2019 The age Authors
- **License:** BSD 3-Clause License

> Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:
> 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
> 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
> 3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

---

## 2. PySide6 & Qt 6 (`QtCore`, `QtGui`, `QtQml`, `QtQuick`, `QtQuickControls2`, `QtQuickDialogs2`, `QtQuickEffects`, `QtQuickLayouts`, `QtSvg`)
- **Upstream:** https://www.qt.io / https://pypi.org/project/PySide6/
- **Copyright:** Copyright (C) The Qt Company Ltd. and other contributors
- **License:** GNU Lesser General Public License v3.0 (LGPL-3.0)

QuantEnc dynamically links against unmodified Qt 6 / PySide6 shared libraries. In accordance with Section 4 of the LGPL-3.0, users may replace or relink the Qt 6 / PySide6 shared libraries in standalone distributions. Full Qt source code is available from https://download.qt.io/official_releases/qt/.

---

## 3. `segno`
- **Upstream:** https://github.com/heuer/segno
- **Copyright:** Copyright (c) 2016 - 2024, Lars Heuer
- **License:** BSD 3-Clause License

> Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:
> 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
> 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
> 3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

---

## 4. JetBrains Mono Font
- **Upstream:** https://github.com/JetBrains/JetBrainsMono
- **Copyright:** Copyright 2020 The JetBrains Mono Project Authors
- **License:** SIL Open Font License 1.1 (OFL-1.1) — https://openfontlicense.org

> This Font Software is licensed under the SIL Open Font License, Version 1.1.
>
> **PERMISSION & CONDITIONS**
> Permission is hereby granted, free of charge, to any person obtaining a copy of the Font Software, to use, study, copy, merge, embed, modify, redistribute, and sell modified and unmodified copies of the Font Software, subject to the following conditions:
> 1. Neither the Font Software nor any of its individual components, in Original or Modified Versions, may be sold by itself.
> 2. Original or Modified Versions of the Font Software may be bundled, redistributed and/or sold with any software, provided that each copy contains the above copyright notice and this license. These can be included either as stand-alone text files, human-readable headers or in the appropriate machine-readable metadata fields within text or binary files as long as those fields can be easily viewed by the user.
> 3. No Modified Version of the Font Software may use the Reserved Font Name(s) unless explicit written permission is granted by the corresponding Copyright Holder. This restriction only applies to the primary font name as presented to the users.
> 4. The name(s) of the Copyright Holder(s) or the Author(s) of the Font Software shall not be used to promote, endorse or advertise any Modified Version, except to acknowledge the contribution(s) of the Copyright Holder(s) and the Author(s) or with their explicit written permission.
> 5. The Font Software, modified or unmodified, in part or in whole, must be distributed entirely under this license, and must not be distributed under any other license. The requirement for fonts to remain under this license does not apply to any document created using the Font Software.
>
> **TERMINATION**
> This license becomes null and void if any of the above conditions are not met.
>
> **DISCLAIMER**
> THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE FONT SOFTWARE OR FROM OTHER DEALINGS IN THE FONT SOFTWARE.

---

## 5. Google Material Symbols
- **Upstream:** https://github.com/google/material-design-icons
- **Copyright:** Copyright Google LLC
- **License:** Apache License 2.0 — https://apache.org/licenses/LICENSE-2.0

---

## 6. EFF Large Diceware Wordlist (`eff_large_wordlist.txt`)
- **Upstream:** https://eff.org/deeplinks/2016/07/new-wordlists-random-passphrases
- **Copyright:** Copyright (c) 2016 Electronic Frontier Foundation (EFF)
- **License:** Creative Commons Attribution 3.0 United States (CC BY 3.0 US) — https://creativecommons.org/licenses/by/3.0/us/

QuantEnc bundles the unmodified 7,776-word EFF Large Wordlist to support high-entropy post-quantum diceware passphrase generation.
