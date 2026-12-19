import Flutter
import UIKit
import AuthenticationServices
import CryptoKit
import Security
import GoogleMaps
#if canImport(workmanager_apple)
import workmanager_apple
#elseif canImport(workmanager)
import workmanager
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding, ASWebAuthenticationPresentationContextProviding {
  private var resultadoPendenteFoto: FlutterResult?
  private var resultadoPendenteApple: FlutterResult?
  private var nonceBrutoAppleAtual: String?
  private var sessaoWebAuthGoogle: ASWebAuthenticationSession?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Chave oficial iOS do projeto app-escalada-croquis (mesma de GoogleService-Info.plist, com Maps SDK for iOS ativo)
    GMSServices.provideAPIKey("AIzaSyBEN0WNF_d3mo1NSNyz1INq_YDedDDIhpo")
#if canImport(workmanager_apple)
    WorkmanagerPlugin.registerLaunchHandlers()
#elseif canImport(workmanager)
    WorkmanagerPlugin.registerLaunchHandlers()
#endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let canalMidia = FlutterMethodChannel(
      name: "app.escalada.croquis/seletor_midia",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    canalMidia.setMethodCallHandler { [weak self] (call, result) in
      guard let self = self else {
        result(nil)
        return
      }
      if call.method == "selecionarFotoPerfil" {
#if targetEnvironment(simulator)
        if self.obterConfiguracaoSmokeSimulator() != nil {
          let tamanho = CGSize(width: 512, height: 512)
          UIGraphicsBeginImageContextWithOptions(tamanho, true, 1.0)
          UIColor(red: 0.88, green: 0.35, blue: 0.28, alpha: 1.0).setFill()
          UIRectFill(CGRect(origin: .zero, size: tamanho))
          let sintetica = UIGraphicsGetImageFromCurrentImageContext()
          UIGraphicsEndImageContext()
          if let dados = sintetica?.jpegData(compressionQuality: 0.88) {
            result(FlutterStandardTypedData(bytes: dados))
            return
          }
        }
#endif
        self.apresentarSeletorFoto(result: result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let canalAutenticacao = FlutterMethodChannel(
      name: "app.escalada.croquis/autenticacao_nativa",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    canalAutenticacao.setMethodCallHandler { [weak self] (call, result) in
      guard let self = self else {
        result(nil)
        return
      }
      let args = call.arguments as? [String: Any]
      let rawNonce = (args?["rawNonce"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
      switch call.method {
      case "solicitarIdTokenApple":
#if targetEnvironment(simulator)
        if let cfgSmoke = self.obterConfiguracaoSmokeSimulator() {
          self.solicitarIdTokenLoopbackSmoke(
            servidorUrl: cfgSmoke.servidorUrl,
            provedor: "apple",
            webClientId: "app.escalada.croquis",
            rawNonce: rawNonce,
            result: result
          )
          return
        }
#endif
        self.iniciarLoginNativoApple(rawNonce: rawNonce, result: result)
      case "solicitarIdTokenGoogle":
        let iosClientIdArg = (args?["iosClientId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let iosClientId = !iosClientIdArg.isEmpty
          ? iosClientIdArg
          : ((Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String)
              ?? "737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k.apps.googleusercontent.com")
#if targetEnvironment(simulator)
        if let cfgSmoke = self.obterConfiguracaoSmokeSimulator() {
          let webClientId = (args?["webClientId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
          self.solicitarIdTokenLoopbackSmoke(
            servidorUrl: cfgSmoke.servidorUrl,
            provedor: "google",
            webClientId: !webClientId.isEmpty ? webClientId : iosClientId,
            rawNonce: rawNonce,
            result: result
          )
          return
        }
#endif
        self.iniciarLoginNativoGoogle(
          rawNonce: rawNonce,
          iosClientId: iosClientId,
          result: result
        )
      default:
        result(FlutterMethodNotImplemented)
      }
    }

#if targetEnvironment(simulator)
    let canalSmokeCi = FlutterMethodChannel(
      name: "app.escalada.croquis/smoke_ci",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    canalSmokeCi.setMethodCallHandler { [weak self] (call, result) in
      guard let self = self else {
        result(["ativo": false])
        return
      }
      if call.method == "obterConfiguracaoSmoke" {
        if let cfg = self.obterConfiguracaoSmokeSimulator() {
          result([
            "ativo": true,
            "servidorUrl": cfg.servidorUrl,
            "token": cfg.token
          ])
        } else {
          result(["ativo": false])
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
#endif
  }

#if targetEnvironment(simulator)
  private func obterConfiguracaoSmokeSimulator() -> (servidorUrl: String, token: String)? {
    let env = ProcessInfo.processInfo.environment
    let srvBruto = (env["ARESTA_SMOKE_SERVER"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let tokBruto = (env["ARESTA_SMOKE_TOKEN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !srvBruto.isEmpty, !tokBruto.isEmpty,
          let comps = URLComponents(string: srvBruto),
          comps.scheme == "http",
          let host = comps.host?.lowercased(),
          let port = comps.port, port > 0 else {
      return nil
    }
    let permitidos: Set<String> = ["127.0.0.1", "localhost", "10.0.2.2"]
    guard permitidos.contains(host) else {
      return nil
    }
    return ("http://\(host):\(port)", tokBruto)
  }

  private func solicitarIdTokenLoopbackSmoke(
    servidorUrl: String,
    provedor: String,
    webClientId: String,
    rawNonce: String?,
    result: @escaping FlutterResult
  ) {
    guard let url = URL(string: "\(servidorUrl)/__smoke__/oidc-token") else {
      result([
        "erroCodigo": "smoke_url_invalida",
        "erroMensagem": "URL inválida do servidor smoke."
      ])
      return
    }
    let nonceEfetivo = (rawNonce != nil && !rawNonce!.isEmpty) ? rawNonce! : gerarNonceAleatorio()
    let nonceHash = sha256Hex(nonceEfetivo)
    var requisicao = URLRequest(url: url)
    requisicao.httpMethod = "POST"
    requisicao.timeoutInterval = 10
    requisicao.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let payload: [String: Any] = [
      "rawNonce": nonceEfetivo,
      "nonceHash": nonceHash,
      "webClientId": webClientId,
      "provedor": provedor
    ]
    requisicao.httpBody = try? JSONSerialization.data(withJSONObject: payload)

    URLSession.shared.dataTask(with: requisicao) { dados, resposta, erro in
      DispatchQueue.main.async {
        if let erro = erro {
          let nsError = erro as NSError
          result([
            "erroCodigo": "\(nsError.domain):\(nsError.code)",
            "erroMensagem": nsError.localizedDescription
          ])
          return
        }
        guard let http = resposta as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let dados = dados,
              let json = (try? JSONSerialization.jsonObject(with: dados)) as? [String: Any],
              let idToken = json["idToken"] as? String,
              !idToken.isEmpty else {
          result([
            "erroCodigo": "smoke_resposta_invalida",
            "erroMensagem": "Falha ao obter idToken do servidor local de smoke."
          ])
          return
        }
        result([
          "idToken": idToken,
          "nonce": nonceEfetivo,
          "email": (json["email"] as? String) ?? "",
          "nomeExibicao": (json["nomeExibicao"] as? String) ?? "Escalador Smoke CI",
          "cancelado": false
        ])
      }
    }.resume()
  }
#endif

  private func iniciarLoginNativoGoogle(
    rawNonce: String?,
    iosClientId: String,
    result: @escaping FlutterResult
  ) {
    let prefixoId = iosClientId.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
    let esquemaCallback = "com.googleusercontent.apps.\(prefixoId)"
    let redirectUri = "\(esquemaCallback):/oauth2redirect"
    let nonceBruto = (rawNonce != nil && !rawNonce!.isEmpty) ? rawNonce! : self.gerarNonceAleatorio()
    let nonceHash = self.sha256Hex(nonceBruto)
    let codeVerifier = self.gerarNonceAleatorio(tamanho: 64)
    let codeChallenge = Data(SHA256.hash(data: Data(codeVerifier.utf8)))
      .base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")

    var componentes = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
    componentes.queryItems = [
      URLQueryItem(name: "client_id", value: iosClientId),
      URLQueryItem(name: "redirect_uri", value: redirectUri),
      URLQueryItem(name: "response_type", value: "code"),
      URLQueryItem(name: "scope", value: "openid email profile"),
      URLQueryItem(name: "nonce", value: nonceHash),
      URLQueryItem(name: "code_challenge", value: codeChallenge),
      URLQueryItem(name: "code_challenge_method", value: "S256")
    ]

    guard let urlAuth = componentes.url else {
      result([
        "erroCodigo": "url_oauth_invalida",
        "erroMensagem": "Não foi possível construir URL OAuth do Google."
      ])
      return
    }

    DispatchQueue.main.async {
      self.sessaoWebAuthGoogle?.cancel()
      let sessao = ASWebAuthenticationSession(
        url: urlAuth,
        callbackURLScheme: esquemaCallback
      ) { [weak self] callbackURL, error in
        self?.sessaoWebAuthGoogle = nil
        if let erroSessao = error as? ASWebAuthenticationSessionError,
           erroSessao.code == .canceledLogin {
          result(["cancelado": true])
          return
        }
        if let error = error {
          let nsError = error as NSError
          result([
            "erroCodigo": "\(nsError.domain):\(nsError.code)",
            "erroMensagem": nsError.localizedDescription
          ])
          return
        }
        guard let callbackURL = callbackURL,
              let itens = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems,
              let codigo = itens.first(where: { $0.name == "code" })?.value else {
          result([
            "erroCodigo": "callback_invalido",
            "erroMensagem": "URL de retorno OAuth sem código de autorização."
          ])
          return
        }
        self?.trocarCodigoGooglePorIdToken(
          codigo: codigo,
          iosClientId: iosClientId,
          redirectUri: redirectUri,
          codeVerifier: codeVerifier,
          nonceBruto: nonceBruto,
          result: result
        )
      }
      sessao.presentationContextProvider = self
      sessao.prefersEphemeralWebBrowserSession = false
      self.sessaoWebAuthGoogle = sessao
      if !sessao.start() {
        self.sessaoWebAuthGoogle = nil
        result([
          "erroCodigo": "sessao_web_nao_iniciada",
          "erroMensagem": "Não foi possível iniciar ASWebAuthenticationSession."
        ])
      }
    }
  }

  private func trocarCodigoGooglePorIdToken(
    codigo: String,
    iosClientId: String,
    redirectUri: String,
    codeVerifier: String,
    nonceBruto: String,
    result: @escaping FlutterResult
  ) {
    guard let urlToken = URL(string: "https://oauth2.googleapis.com/token") else {
      result([
        "erroCodigo": "url_token_invalida",
        "erroMensagem": "Endpoint oauth2.googleapis.com inválido."
      ])
      return
    }
    var req = URLRequest(url: urlToken)
    req.httpMethod = "POST"
    req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    var form = URLComponents()
    form.queryItems = [
      URLQueryItem(name: "client_id", value: iosClientId),
      URLQueryItem(name: "code", value: codigo),
      URLQueryItem(name: "code_verifier", value: codeVerifier),
      URLQueryItem(name: "grant_type", value: "authorization_code"),
      URLQueryItem(name: "redirect_uri", value: redirectUri)
    ]
    req.httpBody = form.percentEncodedQuery?.data(using: .utf8)

    URLSession.shared.dataTask(with: req) { data, _, error in
      if let error = error {
        let nsError = error as NSError
        DispatchQueue.main.async {
          result([
            "erroCodigo": "\(nsError.domain):\(nsError.code)",
            "erroMensagem": nsError.localizedDescription
          ])
        }
        return
      }
      guard let data = data,
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let idToken = json["id_token"] as? String,
            !idToken.isEmpty else {
        DispatchQueue.main.async {
          result([
            "erroCodigo": "troca_token_invalida",
            "erroMensagem": "Resposta sem id_token ao trocar código Google OAuth."
          ])
        }
        return
      }
      DispatchQueue.main.async {
        result([
          "idToken": idToken,
          "nonce": nonceBruto,
          "cancelado": false
        ])
      }
    }.resume()
  }

  private func iniciarLoginNativoApple(rawNonce: String?, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      self.resultadoPendenteApple?(nil)
      self.resultadoPendenteApple = result
      let nonceBruto = (rawNonce != nil && !rawNonce!.isEmpty) ? rawNonce! : self.gerarNonceAleatorio()
      self.nonceBrutoAppleAtual = nonceBruto

      let provedor = ASAuthorizationAppleIDProvider()
      let requisicao = provedor.createRequest()
      requisicao.requestedScopes = [.fullName, .email]
      requisicao.nonce = self.sha256Hex(nonceBruto)

      let controlador = ASAuthorizationController(authorizationRequests: [requisicao])
      controlador.delegate = self
      controlador.presentationContextProvider = self
      controlador.performRequests()
    }
  }

  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
    return self.window ?? UIWindow()
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    return self.window ?? UIWindow()
  }

  func authorizationController(
    controller: ASAuthorizationController,
    didCompleteWithAuthorization authorization: ASAuthorization
  ) {
    let callback = resultadoPendenteApple
    let nonce = nonceBrutoAppleAtual
    resultadoPendenteApple = nil
    nonceBrutoAppleAtual = nil

    guard let credencial = authorization.credential as? ASAuthorizationAppleIDCredential,
          let dadosToken = credencial.identityToken,
          let idToken = String(data: dadosToken, encoding: .utf8) else {
      callback?([
        "erroCodigo": "apple_token_ausente",
        "erroMensagem": "Credencial Apple sem identityToken válido."
      ])
      return
    }

    var partesNome: [String] = []
    if let nome = credencial.fullName?.givenName, !nome.isEmpty {
      partesNome.append(nome)
    }
    if let sobrenome = credencial.fullName?.familyName, !sobrenome.isEmpty {
      partesNome.append(sobrenome)
    }
    let nomeCompleto = partesNome.isEmpty ? nil : partesNome.joined(separator: " ")

    callback?([
      "idToken": idToken,
      "nonce": nonce as Any,
      "nomeExibicao": nomeCompleto as Any,
      "cancelado": false
    ])
  }

  func authorizationController(
    controller: ASAuthorizationController,
    didCompleteWithError error: Error
  ) {
    let callback = resultadoPendenteApple
    resultadoPendenteApple = nil
    nonceBrutoAppleAtual = nil

    if let erroAuth = error as? ASAuthorizationError, erroAuth.code == .canceled {
      callback?(["cancelado": true])
    } else {
      let nsError = error as NSError
      callback?([
        "erroCodigo": "\(nsError.domain):\(nsError.code)",
        "erroMensagem": nsError.localizedDescription
      ])
    }
  }

  private func gerarNonceAleatorio(tamanho: Int = 32) -> String {
    let caracteres = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
    var resultado = ""
    var bytesRestantes = tamanho
    while bytesRestantes > 0 {
      var aleatorios = [UInt8](repeating: 0, count: 16)
      let status = SecRandomCopyBytes(kSecRandomDefault, aleatorios.count, &aleatorios)
      if status != errSecSuccess {
        return UUID().uuidString.replacingOccurrences(of: "-", with: "")
      }
      for byte in aleatorios where bytesRestantes > 0 {
        if Int(byte) < caracteres.count {
          resultado.append(caracteres[Int(byte)])
          bytesRestantes -= 1
        }
      }
    }
    return resultado
  }

  private func sha256Hex(_ texto: String) -> String {
    let dados = Data(texto.utf8)
    let resumo = SHA256.hash(data: dados)
    return resumo.compactMap { String(format: "%02x", $0) }.joined()
  }

  private func apresentarSeletorFoto(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let rootVC = self.window?.rootViewController,
            UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
        result(nil)
        return
      }
      self.resultadoPendenteFoto?(nil)
      self.resultadoPendenteFoto = result
      let picker = UIImagePickerController()
      picker.sourceType = .photoLibrary
      picker.allowsEditing = true
      picker.delegate = self
      rootVC.present(picker, animated: true)
    }
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]
  ) {
    let callback = resultadoPendenteFoto
    resultadoPendenteFoto = nil
    picker.dismiss(animated: true)
    let imagem = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
    guard let img = imagem else {
      callback?(nil)
      return
    }
    let largura = img.size.width
    let altura = img.size.height
    let lado = min(largura, altura)
    guard lado > 0 else {
      callback?(nil)
      return
    }
    let origemX = (largura - lado) / 2.0
    let origemY = (altura - lado) / 2.0
    let escala = 512.0 / lado
    let tamanho = CGSize(width: 512, height: 512)
    DispatchQueue.global(qos: .userInitiated).async {
      let formato = UIGraphicsImageRendererFormat()
      formato.scale = 1.0
      formato.opaque = true
      let renderer = UIGraphicsImageRenderer(size: tamanho, format: formato)
      let redimensionada = renderer.image { _ in
        img.draw(
          in: CGRect(
            x: -origemX * escala,
            y: -origemY * escala,
            width: largura * escala,
            height: altura * escala
          )
        )
      }
      let dados = redimensionada.jpegData(compressionQuality: 0.90)
      DispatchQueue.main.async {
        if let dados = dados {
          callback?(FlutterStandardTypedData(bytes: dados))
        } else {
          callback?(nil)
        }
      }
    }
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    let callback = resultadoPendenteFoto
    resultadoPendenteFoto = nil
    picker.dismiss(animated: true)
    callback?(nil)
  }
}
