
library(shiny)
library(reticulate)

# ==========================================
# 1. CONNEXION PYTHON
# ==========================================

python_path <- "C:/Users/ASUS/Desktop/Projet_Set_Covering/Python"

py_run_string(sprintf(
  "import sys; sys.path.insert(0, r'%s')",
  python_path
))

py_run_string("import importlib, experiments; importlib.reload(experiments)")

experiments <- import("experiments")


# ==========================================
# 2. DESIGN CSS
# ==========================================

style <- "
body {
  background-color: #f3f6fb;
  font-family: Arial, sans-serif;
  color: #24344d;
}

.main-header {
  background: linear-gradient(120deg, #142d52, #2463a6);
  color: white;
  padding: 28px;
  border-radius: 12px;
  margin-bottom: 25px;
}

.main-header h1 {
  font-size: 30px;
  font-weight: bold;
  margin-top: 0;
}

.main-header p {
  color: #dbeafe;
  margin-bottom: 0;
}

.sidebar {
  background: white;
  padding: 22px;
  border-radius: 12px;
  box-shadow: 0 2px 12px rgba(0,0,0,0.06);
}

.section-card {
  background: white;
  padding: 20px;
  border-radius: 12px;
  margin-bottom: 22px;
  box-shadow: 0 2px 12px rgba(0,0,0,0.05);
}

.kpi-card {
  background: white;
  padding: 20px;
  border-radius: 12px;
  border-left: 5px solid #2874c7;
  box-shadow: 0 2px 12px rgba(0,0,0,0.05);
  min-height: 105px;
  margin-bottom: 15px;
}

.kpi-label {
  color: #718096;
  font-size: 13px;
  margin-bottom: 8px;
}

.kpi-value {
  font-size: 27px;
  font-weight: bold;
  color: #17365d;
}

.btn-primary {
  background-color: #2463a6;
  border-color: #2463a6;
  border-radius: 7px;
  font-weight: bold;
}

.btn-primary:hover {
  background-color: #173f70;
}

h3 {
  color: #17365d;
  font-weight: bold;
}

.footer {
  text-align: center;
  color: #8290a5;
  padding: 20px;
  font-size: 12px;
}
"


# ==========================================
# 3. CONVERSION DES RESULTATS
# ==========================================

convertir_resultats <- function(x, nom_algo) {
  
  x <- py_to_r(x)
  
  df <- do.call(rbind, lapply(x, function(item) {
    
    optimal <- item$Optimal
    
    if (is.null(optimal)) {
      optimal <- NA
    }
    
    data.frame(
      Dataset = as.character(item$Dataset),
      Zones = as.numeric(item$Nombre_zones),
      Cameras = as.numeric(item$Nombre_cameras),
      Selection = as.numeric(item$Nombre_cameras_choisies),
      Temps = as.numeric(item$Temps),
      Couverture = as.logical(item$Couverture_complete),
      Optimal = as.logical(optimal),
      stringsAsFactors = FALSE
    )
  }))
  
  df$Algorithme <- nom_algo
  
  df
}


# ==========================================
# 4. INTERFACE UTILISATEUR
# ==========================================

ui <- fluidPage(
  
  tags$head(
    tags$style(HTML(style))
  ),
  
  div(
    class = "main-header",
    h1("SET COVERING"),
    p("Tableau de bord interactif - Analyse et comparaison des algorithmes")
  ),
  
  sidebarLayout(
    
    sidebarPanel(
      width = 3,
      
      div(
        class = "sidebar",
        
        h3("Paramètres"),
        
        selectInput(
          "dataset",
          "Choisir un dataset :",
          choices = c("Petite", "Moyenne", "Grande")
        ),
        
        actionButton(
          "executer",
          "Lancer les algorithmes",
          class = "btn-primary",
          width = "100%"
        ),
        
        br(), br(),
        
        p("Algorithmes étudiés :"),
        
        tags$ul(
          tags$li("Greedy"),
          tags$li("Branch & Bound"),
          tags$li("Algorithme génétique")
        ),
        
        hr(),
        
        p("Données : 3 datasets"),
        p("Objectif : Couverture complète des zones")
      )
    ),
    
    mainPanel(
      width = 9,
      
      h3("Indicateurs de performance"),
      
      uiOutput("indicateurs"),
      
      div(
        class = "section-card",
        h3("Tableau comparatif"),
        p("Résultats des trois algorithmes pour le dataset sélectionné."),
        tableOutput("tableau")
      ),
      
      fluidRow(
        
        column(
          6,
          div(
            class = "section-card",
            h3("Nombre de caméras"),
            plotOutput("graphique_cameras", height = "300px")
          )
        ),
        
        column(
          6,
          div(
            class = "section-card",
            h3("Temps d'exécution"),
            plotOutput("graphique_temps", height = "300px")
          )
        )
      ),
      
      div(
        class = "section-card",
        h3("État des solutions"),
        tableOutput("etat_solutions")
      ),
      
      # ========================================
      # PASSAGE A L'ECHELLE
      # ========================================
      
      div(
        class = "section-card",
        h3("Étude du passage à l'échelle"),
        p("Analyse des performances selon la taille des datasets."),
        tableOutput("tableau_echelle")
      ),
      
      fluidRow(
        
        column(
          6,
          div(
            class = "section-card",
            h3("Évolution du temps d'exécution"),
            plotOutput("graphique_echelle_temps", height = "350px")
          )
        ),
        
        column(
          6,
          div(
            class = "section-card",
            h3("Évolution du nombre de caméras"),
            plotOutput("graphique_echelle_cameras", height = "350px")
          )
        )
      )
    )
  ),
  
  div(
    class = "footer",
    "Projet Set Covering - Comparaison des algorithmes"
  )
)


# ==========================================
# 5. SERVEUR
# ==========================================

server <- function(input, output, session) {
  
  resultats <- reactiveVal(NULL)
  
  observeEvent(input$executer, {
    
    withProgress(
      message = "Exécution des algorithmes...",
      value = 0, {
        
        incProgress(0.1, detail = "Algorithme Greedy")
        
        greedy <- experiments$executer_greedy()
        
        incProgress(0.3, detail = "Branch & Bound")
        
        bb <- experiments$executer_branch_and_bound()
        
        incProgress(0.3, detail = "Algorithme génétique")
        
        ga <- experiments$executer_genetic_algorithm()
        
        incProgress(0.2, detail = "Préparation des résultats")
        
        df_greedy <- convertir_resultats(greedy, "Greedy")
        df_bb <- convertir_resultats(bb, "Branch & Bound")
        df_ga <- convertir_resultats(ga, "Génétique")
        
        donnees <- rbind(df_greedy, df_bb, df_ga)
        
        resultats(donnees)
      }
    )
  })
  
  
  # ========================================
  # 6. INDICATEURS KPI
  # ========================================
  
  output$indicateurs <- renderUI({
    
    req(resultats())
    
    df <- subset(
      resultats(),
      Dataset == input$dataset
    )
    
    meilleure_solution <- min(df$Selection)
    
    temps_rapide <- min(df$Temps)
    
    couverture <- sum(df$Couverture)
    
    fluidRow(
      
      column(
        4,
        div(
          class = "kpi-card",
          div(class = "kpi-label", "Nombre de zones"),
          div(class = "kpi-value", df$Zones[1])
        )
      ),
      
      column(
        4,
        div(
          class = "kpi-card",
          div(class = "kpi-label", "Meilleur nombre de caméras"),
          div(class = "kpi-value", meilleure_solution)
        )
      ),
      
      column(
        4,
        div(
          class = "kpi-card",
          div(class = "kpi-label", "Couvertures complètes"),
          div(class = "kpi-value", paste(couverture, "/ 3"))
        )
      )
    )
  })
  
  
  # ========================================
  # 7. TABLEAU COMPARATIF
  # ========================================
  
  output$tableau <- renderTable({
    
    req(resultats())
    
    df <- subset(
      resultats(),
      Dataset == input$dataset
    )
    
    data.frame(
      Algorithme = df$Algorithme,
      `Caméras choisies` = df$Selection,
      `Temps (secondes)` = sprintf("%.6f", df$Temps),
      `Couverture complète` = ifelse(
        df$Couverture, "Oui", "Non"
      ),
      `Optimalité prouvée` = ifelse(
        is.na(df$Optimal), "Non évaluée",
        ifelse(df$Optimal, "Oui", "Non")
      ),
      check.names = FALSE
    )
    
  }, striped = TRUE, bordered = TRUE, hover = TRUE)
  
  
  # ========================================
  # 8. GRAPHIQUE CAMERAS
  # ========================================
  
  output$graphique_cameras <- renderPlot({
    
    req(resultats())
    
    df <- subset(
      resultats(),
      Dataset == input$dataset
    )
    
    valeurs <- df$Selection
    
    positions <- barplot(
      valeurs,
      names.arg = df$Algorithme,
      col = c("#2874c7", "#17365d", "#53a6c8"),
      main = "Comparaison du nombre de caméras",
      ylab = "Nombre de caméras",
      border = NA,
      las = 1,
      ylim = c(0, max(valeurs) * 1.20 + 1)
    )
    
    text(
      x = positions,
      y = valeurs,
      labels = valeurs,
      pos = 3,
      font = 2,
      cex = 1.1
    )
  })
  
  
  # ========================================
  # 9. GRAPHIQUE TEMPS
  # ========================================
  
  output$graphique_temps <- renderPlot({
    
    req(resultats())
    
    df <- subset(
      resultats(),
      Dataset == input$dataset
    )
    
    valeurs <- df$Temps
    
    positions <- barplot(
      valeurs,
      names.arg = df$Algorithme,
      col = c("#2874c7", "#17365d", "#53a6c8"),
      main = "Comparaison des temps",
      ylab = "Temps en secondes",
      border = NA,
      las = 1,
      ylim = c(0, max(valeurs) * 1.25 + 0.001)
    )
    
    text(
      x = positions,
      y = valeurs,
      labels = sprintf("%.6f", valeurs),
      pos = 3,
      font = 2,
      cex = 0.9
    )
  })
  
  
  # ========================================
  # 10. ETAT DES SOLUTIONS
  # ========================================
  
  output$etat_solutions <- renderTable({
    
    req(resultats())
    
    df <- subset(
      resultats(),
      Dataset == input$dataset
    )
    
    data.frame(
      Algorithme = df$Algorithme,
      Couverture = ifelse(
        df$Couverture, "Complète", "Incomplète"
      ),
      Optimalité = ifelse(
        is.na(df$Optimal), "Non évaluée",
        ifelse(df$Optimal, "Prouvée", "Non prouvée")
      )
    )
    
  }, striped = TRUE, bordered = TRUE)
  
  
  # ========================================
  # 11. TABLEAU DU PASSAGE A L'ECHELLE
  # ========================================
  
  output$tableau_echelle <- renderTable({
    
    req(resultats())
    
    df <- resultats()
    
    ordre <- c("Petite", "Moyenne", "Grande")
    
    df$Dataset <- factor(df$Dataset, levels = ordre)
    
    df <- df[order(df$Dataset, df$Algorithme), ]
    
    data.frame(
      Dataset = as.character(df$Dataset),
      `Nombre de zones` = df$Zones,
      `Nombre de caméras disponibles` = df$Cameras,
      Algorithme = df$Algorithme,
      `Caméras choisies` = df$Selection,
      `Temps (secondes)` = sprintf("%.6f", df$Temps),
      `Couverture complète` = ifelse(
        df$Couverture, "Oui", "Non"
      ),
      `Optimalité prouvée` = ifelse(
        is.na(df$Optimal), "Non évaluée",
        ifelse(df$Optimal, "Oui", "Non")
      ),
      check.names = FALSE
    )
    
  }, striped = TRUE, bordered = TRUE, hover = TRUE)
  
  
  # ========================================
  # 12. EVOLUTION DU TEMPS D'EXECUTION
  # ========================================
  
  output$graphique_echelle_temps <- renderPlot({
    
    req(resultats())
    
    df <- resultats()
    
    datasets <- c("Petite", "Moyenne", "Grande")
    
    algorithmes <- c("Greedy", "Branch & Bound", "Génétique")
    
    couleurs <- c("#2874c7", "#17365d", "#53a6c8")
    
    valeurs <- df$Temps[df$Temps > 0]
    
    plot(
      NA,
      xlim = c(1, 3),
      ylim = range(valeurs),
      log = "y",
      xaxt = "n",
      xlab = "Taille du dataset",
      ylab = "Temps en secondes (échelle logarithmique)",
      main = "Évolution du temps d'exécution"
    )
    
    axis(1, at = 1:3, labels = datasets)
    
    grid()
    
    for (i in seq_along(algorithmes)) {
      
      dfa <- df[df$Algorithme == algorithmes[i], ]
      
      dfa <- dfa[match(datasets, dfa$Dataset), ]
      
      lines(
        1:3,
        dfa$Temps,
        type = "b",
        pch = 19,
        lwd = 2,
        col = couleurs[i]
      )
    }
    
    legend(
      "topleft",
      legend = algorithmes,
      col = couleurs,
      lty = 1,
      pch = 19,
      cex = 0.8
    )
    
  })
  
  
  # ========================================
  # 13. EVOLUTION DU NOMBRE DE CAMERAS
  # ========================================
  
  output$graphique_echelle_cameras <- renderPlot({
    
    req(resultats())
    
    df <- resultats()
    
    datasets <- c("Petite", "Moyenne", "Grande")
    
    algorithmes <- c("Greedy", "Branch & Bound", "Génétique")
    
    couleurs <- c("#2874c7", "#17365d", "#53a6c8")
    
    plot(
      NA,
      xlim = c(1, 3),
      ylim = c(0, max(df$Selection) * 1.2 + 1),
      xaxt = "n",
      xlab = "Taille du dataset",
      ylab = "Nombre de caméras choisies",
      main = "Évolution du nombre de caméras"
    )
    
    axis(1, at = 1:3, labels = datasets)
    
    grid()
    
    for (i in seq_along(algorithmes)) {
      
      dfa <- df[df$Algorithme == algorithmes[i], ]
      
      dfa <- dfa[match(datasets, dfa$Dataset), ]
      
      lines(
        1:3,
        dfa$Selection,
        type = "b",
        pch = 19,
        lwd = 2,
        col = couleurs[i]
      )
    }
    
    legend(
      "topleft",
      legend = algorithmes,
      col = couleurs,
      lty = 1,
      pch = 19,
      cex = 0.8
    )
    
  })
  
}


# ==========================================
# 14. LANCEMENT
# ==========================================

shinyApp(ui = ui, server = server)

