//
//  TriviaDuelGame.swift
//  ArenaStake
//
//  Trivia Duel - Answer questions, get 3 lives, first question is do-or-die
//

import SwiftUI

// MARK: - Question Model

struct TriviaQuestion: Identifiable {
    let id = UUID()
    let question: String
    let correctAnswer: String
    let wrongAnswers: [String]
    
    var allAnswers: [String] {
        (wrongAnswers + [correctAnswer]).shuffled()
    }
}

// MARK: - Questions Database

struct TriviaQuestions {
    
    // The special first question - get it wrong and you lose immediately
    static let cookieMonsterQuestion = TriviaQuestion(
        question: "If it takes 1 hour to cook a batch of cookies, and Cookie Monster has 15 ovens working 24 hours a day every day for 5 years, how long would it take Cookie Monster to make 6,000,000 batches of cookies?",
        correctAnswer: "46 years",
        wrongAnswers: ["5 years", "12 years", "100 years"]
    )
    
    // All regular questions from the document
    static let allQuestions: [TriviaQuestion] = [
        TriviaQuestion(
            question: "What year was Roe v. Wade overturned in the United States?",
            correctAnswer: "2022",
            wrongAnswers: ["2020", "2021", "2023"]
        ),
        TriviaQuestion(
            question: "Which country has the world's largest prison population per capita?",
            correctAnswer: "United States",
            wrongAnswers: ["China", "Russia", "Brazil"]
        ),
        TriviaQuestion(
            question: "What is the most banned book in U.S. schools in recent years?",
            correctAnswer: "Gender Queer by Maia Kobabe",
            wrongAnswers: ["The Catcher in the Rye", "To Kill a Mockingbird", "1984"]
        ),
        TriviaQuestion(
            question: "Which social media platform was banned in India in 2020?",
            correctAnswer: "TikTok",
            wrongAnswers: ["Facebook", "Twitter", "Instagram"]
        ),
        TriviaQuestion(
            question: "What percentage of scientists agree that climate change is primarily caused by human activity?",
            correctAnswer: "Over 97%",
            wrongAnswers: ["About 50%", "Around 75%", "About 85%"]
        ),
        TriviaQuestion(
            question: "Which U.S. president pardoned Richard Nixon?",
            correctAnswer: "Gerald Ford",
            wrongAnswers: ["Jimmy Carter", "Ronald Reagan", "George H.W. Bush"]
        ),
        TriviaQuestion(
            question: "In what year did the U.S. Supreme Court legalize same-sex marriage nationwide?",
            correctAnswer: "2015",
            wrongAnswers: ["2012", "2017", "2020"]
        ),
        TriviaQuestion(
            question: "What is the name of the policy that separated families at the U.S.-Mexico border?",
            correctAnswer: "Zero Tolerance Policy",
            wrongAnswers: ["Border Security Act", "Family First Initiative", "Immigration Reform Policy"]
        ),
        TriviaQuestion(
            question: "Which country performed the most nuclear weapons tests in history?",
            correctAnswer: "United States",
            wrongAnswers: ["Russia", "China", "France"]
        ),
        TriviaQuestion(
            question: "What year did the Iraq War begin?",
            correctAnswer: "2003",
            wrongAnswers: ["2001", "2005", "2007"]
        ),
        TriviaQuestion(
            question: "Which pharmaceutical company was found liable for fueling the opioid crisis?",
            correctAnswer: "Purdue Pharma",
            wrongAnswers: ["Pfizer", "Johnson & Johnson", "Merck"]
        ),
        TriviaQuestion(
            question: "What is the name of the movement that began after George Floyd's death?",
            correctAnswer: "Black Lives Matter",
            wrongAnswers: ["March for Justice", "Equal Rights Now", "Justice for All"]
        ),
        TriviaQuestion(
            question: "Which country has the highest gun ownership rate per capita?",
            correctAnswer: "United States",
            wrongAnswers: ["Switzerland", "Canada", "Yemen"]
        ),
        TriviaQuestion(
            question: "What year was the death penalty abolished in the United Kingdom?",
            correctAnswer: "1965",
            wrongAnswers: ["1945", "1980", "1999"]
        ),
        TriviaQuestion(
            question: "Which tech company was broken up by antitrust laws in 1984?",
            correctAnswer: "AT&T",
            wrongAnswers: ["IBM", "Microsoft", "Standard Oil"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial pipeline that sparked protests in North Dakota?",
            correctAnswer: "Dakota Access Pipeline",
            wrongAnswers: ["Keystone XL Pipeline", "Trans-Alaska Pipeline", "Northern Gateway Pipeline"]
        ),
        TriviaQuestion(
            question: "Which country has the most surveillance cameras per capita?",
            correctAnswer: "China",
            wrongAnswers: ["United Kingdom", "United States", "Russia"]
        ),
        TriviaQuestion(
            question: "What year did WikiLeaks release classified U.S. military documents?",
            correctAnswer: "2010",
            wrongAnswers: ["2008", "2012", "2015"]
        ),
        TriviaQuestion(
            question: "Which U.S. president authorized the use of atomic bombs on Japan?",
            correctAnswer: "Harry S. Truman",
            wrongAnswers: ["Franklin D. Roosevelt", "Dwight D. Eisenhower", "John F. Kennedy"]
        ),
        TriviaQuestion(
            question: "What is the name of the immigration policy that protects young undocumented immigrants?",
            correctAnswer: "DACA",
            wrongAnswers: ["DREAM Act", "Safe Haven Policy", "Youth Protection Act"]
        ),
        TriviaQuestion(
            question: "Which country left the European Union in 2020?",
            correctAnswer: "United Kingdom",
            wrongAnswers: ["Greece", "Poland", "Hungary"]
        ),
        TriviaQuestion(
            question: "What year was the Patriot Act passed?",
            correctAnswer: "2001",
            wrongAnswers: ["1999", "2003", "2005"]
        ),
        TriviaQuestion(
            question: "Which company owns Facebook, Instagram, and WhatsApp?",
            correctAnswer: "Meta",
            wrongAnswers: ["Google", "Microsoft", "Amazon"]
        ),
        TriviaQuestion(
            question: "What is the name of the wall built to separate Israel and Palestinian territories?",
            correctAnswer: "Israeli West Bank Barrier",
            wrongAnswers: ["Gaza Wall", "Jerusalem Divide", "Palestine Border Fence"]
        ),
        TriviaQuestion(
            question: "Which country has mandatory military service for both men and women?",
            correctAnswer: "Israel",
            wrongAnswers: ["South Korea", "Russia", "Turkey"]
        ),
        TriviaQuestion(
            question: "What year did the U.S. withdraw troops from Afghanistan?",
            correctAnswer: "2021",
            wrongAnswers: ["2019", "2020", "2022"]
        ),
        TriviaQuestion(
            question: "Which pharmaceutical drug was originally marketed as non-addictive but led to widespread addiction?",
            correctAnswer: "OxyContin",
            wrongAnswers: ["Vicodin", "Xanax", "Adderall"]
        ),
        TriviaQuestion(
            question: "What is the name of China's social credit system?",
            correctAnswer: "Social Credit System",
            wrongAnswers: ["Citizen Score", "Trust Rating", "Harmony Index"]
        ),
        TriviaQuestion(
            question: "Which country has the highest incarceration rate for women?",
            correctAnswer: "United States",
            wrongAnswers: ["Thailand", "Russia", "Brazil"]
        ),
        TriviaQuestion(
            question: "What year was Edward Snowden granted asylum in Russia?",
            correctAnswer: "2013",
            wrongAnswers: ["2011", "2015", "2017"]
        ),
        TriviaQuestion(
            question: "Which tech billionaire bought Twitter in 2022?",
            correctAnswer: "Elon Musk",
            wrongAnswers: ["Jeff Bezos", "Mark Zuckerberg", "Bill Gates"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial facial recognition company used by law enforcement?",
            correctAnswer: "Clearview AI",
            wrongAnswers: ["FaceMatch", "RecogniTech", "IdentityAI"]
        ),
        TriviaQuestion(
            question: "Which country has the world's longest-running embargo against it?",
            correctAnswer: "Cuba",
            wrongAnswers: ["North Korea", "Iran", "Venezuela"]
        ),
        TriviaQuestion(
            question: "What year did the #MeToo movement go viral?",
            correctAnswer: "2017",
            wrongAnswers: ["2015", "2018", "2020"]
        ),
        TriviaQuestion(
            question: "Which country performed forced sterilizations on Uyghur Muslims?",
            correctAnswer: "China",
            wrongAnswers: ["Russia", "India", "Myanmar"]
        ),
        TriviaQuestion(
            question: "What is the name of the policy that allows terminally ill patients to end their lives?",
            correctAnswer: "Medical Assistance in Dying",
            wrongAnswers: ["Comfort Care Act", "End of Life Choice", "Peaceful Transition Law"]
        ),
        TriviaQuestion(
            question: "Which company was found guilty of manipulating emissions tests in the 'Dieselgate' scandal?",
            correctAnswer: "Volkswagen",
            wrongAnswers: ["BMW", "Ford", "Toyota"]
        ),
        TriviaQuestion(
            question: "What year was the Confederate flag removed from the South Carolina State House?",
            correctAnswer: "2015",
            wrongAnswers: ["2012", "2018", "2020"]
        ),
        TriviaQuestion(
            question: "Which country banned the burqa in public spaces?",
            correctAnswer: "France",
            wrongAnswers: ["Germany", "United Kingdom", "Spain"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial citizenship law passed in India in 2019?",
            correctAnswer: "Citizenship Amendment Act",
            wrongAnswers: ["National Registry Bill", "Immigration Reform Act", "Border Security Law"]
        ),
        TriviaQuestion(
            question: "Which U.S. state was the last to legalize interracial marriage?",
            correctAnswer: "Alabama",
            wrongAnswers: ["Mississippi", "Georgia", "South Carolina"]
        ),
        TriviaQuestion(
            question: "What year did Russia annex Crimea?",
            correctAnswer: "2014",
            wrongAnswers: ["2012", "2016", "2018"]
        ),
        TriviaQuestion(
            question: "Which country has the highest rate of femicide in the world?",
            correctAnswer: "El Salvador",
            wrongAnswers: ["Brazil", "Mexico", "South Africa"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of using algorithms to predict crime?",
            correctAnswer: "Predictive Policing",
            wrongAnswers: ["Crime Forecasting", "AI Justice", "PreCrime Analysis"]
        ),
        TriviaQuestion(
            question: "Which company was accused of exploiting child labor for cobalt mining?",
            correctAnswer: "Tesla",
            wrongAnswers: ["Ford", "General Motors", "Volkswagen"]
        ),
        TriviaQuestion(
            question: "What year was the Chinese government's Tiananmen Square massacre?",
            correctAnswer: "1989",
            wrongAnswers: ["1979", "1991", "1995"]
        ),
        TriviaQuestion(
            question: "Which country has mandatory voting laws?",
            correctAnswer: "Australia",
            wrongAnswers: ["United States", "Canada", "United Kingdom"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of editing human embryo genes?",
            correctAnswer: "CRISPR gene editing",
            wrongAnswers: ["DNA Splicing", "Genetic Modification Therapy", "Embryo Enhancement"]
        ),
        TriviaQuestion(
            question: "Which U.S. president was impeached twice?",
            correctAnswer: "Donald Trump",
            wrongAnswers: ["Bill Clinton", "Richard Nixon", "Andrew Johnson"]
        ),
        TriviaQuestion(
            question: "What year did the Flint water crisis begin?",
            correctAnswer: "2014",
            wrongAnswers: ["2012", "2016", "2018"]
        ),
        TriviaQuestion(
            question: "Which country has the highest rate of child marriage?",
            correctAnswer: "Niger",
            wrongAnswers: ["India", "Bangladesh", "Afghanistan"]
        ),
        TriviaQuestion(
            question: "Which company was ordered to pay billions for its role in the Roundup cancer cases?",
            correctAnswer: "Bayer",
            wrongAnswers: ["DuPont", "BASF", "Dow Chemical"]
        ),
        TriviaQuestion(
            question: "What year was conversion therapy banned in Canada?",
            correctAnswer: "2021",
            wrongAnswers: ["2018", "2019", "2023"]
        ),
        TriviaQuestion(
            question: "Which country performed the largest number of executions in 2023?",
            correctAnswer: "China",
            wrongAnswers: ["Iran", "Saudi Arabia", "United States"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial border wall between the U.S. and Mexico?",
            correctAnswer: "U.S.-Mexico Border Wall",
            wrongAnswers: ["Southern Barrier", "America First Wall", "Freedom Fence"]
        ),
        TriviaQuestion(
            question: "Which tech company was accused of anti-competitive practices in the EU?",
            correctAnswer: "Google",
            wrongAnswers: ["Microsoft", "Facebook", "Twitter"]
        ),
        TriviaQuestion(
            question: "What year did Myanmar's military coup occur?",
            correctAnswer: "2021",
            wrongAnswers: ["2019", "2020", "2022"]
        ),
        TriviaQuestion(
            question: "Which country has the highest maternal mortality rate in the developed world?",
            correctAnswer: "United States",
            wrongAnswers: ["Italy", "Japan", "Australia"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of separating children by academic ability?",
            correctAnswer: "Tracking",
            wrongAnswers: ["Streaming", "Ability Grouping", "Tiered Learning"]
        ),
        TriviaQuestion(
            question: "Which company faced backlash for manufacturing cigarettes despite knowing health risks?",
            correctAnswer: "Philip Morris",
            wrongAnswers: ["R.J. Reynolds", "British American Tobacco", "Lorillard"]
        ),
        TriviaQuestion(
            question: "What year was the Paris Climate Agreement signed?",
            correctAnswer: "2015",
            wrongAnswers: ["2012", "2017", "2019"]
        ),
        TriviaQuestion(
            question: "Which country banned abortion entirely with no exceptions?",
            correctAnswer: "El Salvador",
            wrongAnswers: ["Poland", "Ireland", "Malta"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of using drones for targeted killings?",
            correctAnswer: "Drone Strikes",
            wrongAnswers: ["Aerial Operations", "Remote Engagement", "Precision Warfare"]
        ),
        TriviaQuestion(
            question: "Which U.S. state was the first to legalize recreational marijuana?",
            correctAnswer: "Colorado",
            wrongAnswers: ["California", "Oregon", "Washington"]
        ),
        TriviaQuestion(
            question: "What year did the Syrian civil war begin?",
            correctAnswer: "2011",
            wrongAnswers: ["2009", "2013", "2015"]
        ),
        TriviaQuestion(
            question: "Which country has mandatory quotas for women in parliament?",
            correctAnswer: "Rwanda",
            wrongAnswers: ["Sweden", "Norway", "Finland"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of extracting natural gas by fracturing rock?",
            correctAnswer: "Fracking",
            wrongAnswers: ["Drilling", "Mining", "Tapping"]
        ),
        TriviaQuestion(
            question: "Which company was found liable for the Deepwater Horizon oil spill?",
            correctAnswer: "BP",
            wrongAnswers: ["ExxonMobil", "Shell", "Chevron"]
        ),
        TriviaQuestion(
            question: "What year did Hong Kong's pro-democracy protests reach their peak?",
            correctAnswer: "2019",
            wrongAnswers: ["2017", "2020", "2021"]
        ),
        TriviaQuestion(
            question: "Which country has the highest wealth inequality?",
            correctAnswer: "South Africa",
            wrongAnswers: ["United States", "Brazil", "Russia"]
        ),
        TriviaQuestion(
            question: "Which pharmaceutical company raised the price of EpiPens by over 400%?",
            correctAnswer: "Mylan",
            wrongAnswers: ["Pfizer", "Merck", "AstraZeneca"]
        ),
        TriviaQuestion(
            question: "What year was net neutrality repealed in the United States?",
            correctAnswer: "2017",
            wrongAnswers: ["2015", "2019", "2021"]
        ),
        TriviaQuestion(
            question: "Which country has mandatory organ donation unless you opt out?",
            correctAnswer: "Spain",
            wrongAnswers: ["Germany", "United Kingdom", "Canada"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial AI system that generates realistic fake videos?",
            correctAnswer: "Deepfake",
            wrongAnswers: ["FakeGen", "VideoAI", "SynthMedia"]
        ),
        TriviaQuestion(
            question: "Which company faced boycotts for its stance on LGBTQ+ issues?",
            correctAnswer: "Chick-fil-A",
            wrongAnswers: ["McDonald's", "Wendy's", "KFC"]
        ),
        TriviaQuestion(
            question: "What year did the Rohingya genocide in Myanmar intensify?",
            correctAnswer: "2017",
            wrongAnswers: ["2015", "2019", "2021"]
        ),
        TriviaQuestion(
            question: "Which country has the highest rate of child poverty in the developed world?",
            correctAnswer: "United States",
            wrongAnswers: ["United Kingdom", "Spain", "Italy"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of paying athletes in college sports?",
            correctAnswer: "NIL deals",
            wrongAnswers: ["Athletic Scholarships Plus", "College Pay System", "Sports Compensation Program"]
        ),
        TriviaQuestion(
            question: "Which company was accused of union-busting tactics?",
            correctAnswer: "Amazon",
            wrongAnswers: ["Apple", "Google", "Microsoft"]
        ),
        TriviaQuestion(
            question: "What year was the Iran nuclear deal signed?",
            correctAnswer: "2015",
            wrongAnswers: ["2012", "2017", "2019"]
        ),
        TriviaQuestion(
            question: "Which country banned single-use plastics nationwide?",
            correctAnswer: "Canada",
            wrongAnswers: ["United States", "Australia", "Japan"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of solitary confinement in prisons?",
            correctAnswer: "Solitary Confinement",
            wrongAnswers: ["Isolation Housing", "Restricted Detention", "Secure Separation"]
        ),
        TriviaQuestion(
            question: "Which tech company faced scrutiny for its treatment of Uyghur Muslims in China?",
            correctAnswer: "Apple",
            wrongAnswers: ["Samsung", "Sony", "LG"]
        ),
        TriviaQuestion(
            question: "What year did the Saudi journalist Jamal Khashoggi get killed?",
            correctAnswer: "2018",
            wrongAnswers: ["2016", "2019", "2020"]
        ),
        TriviaQuestion(
            question: "Which country has the highest rate of deforestation?",
            correctAnswer: "Brazil",
            wrongAnswers: ["Indonesia", "Congo", "Russia"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of gerrymandering voting districts?",
            correctAnswer: "Gerrymandering",
            wrongAnswers: ["District Mapping", "Vote Redistribution", "Electoral Zoning"]
        ),
        TriviaQuestion(
            question: "Which company was found to have used child labor in its supply chain?",
            correctAnswer: "Nestlé",
            wrongAnswers: ["Kraft", "Unilever", "Mars"]
        ),
        TriviaQuestion(
            question: "What year did the Taliban retake control of Afghanistan?",
            correctAnswer: "2021",
            wrongAnswers: ["2019", "2020", "2022"]
        ),
        TriviaQuestion(
            question: "Which country has mandatory military conscription for all citizens?",
            correctAnswer: "South Korea",
            wrongAnswers: ["Japan", "Philippines", "Thailand"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of charging cash bail for pretrial release?",
            correctAnswer: "Cash Bail System",
            wrongAnswers: ["Pretrial Bond", "Release Payment", "Freedom Fee"]
        ),
        TriviaQuestion(
            question: "Which company faced lawsuits for the Cambridge Analytica data scandal?",
            correctAnswer: "Facebook",
            wrongAnswers: ["Twitter", "Google", "LinkedIn"]
        ),
        TriviaQuestion(
            question: "What year was the genocide in Rwanda?",
            correctAnswer: "1994",
            wrongAnswers: ["1990", "1996", "1998"]
        ),
        TriviaQuestion(
            question: "Which country has the highest rate of gun deaths in the developed world?",
            correctAnswer: "United States",
            wrongAnswers: ["Canada", "France", "Germany"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of testing products on animals?",
            correctAnswer: "Animal Testing",
            wrongAnswers: ["Lab Trials", "Pre-Human Testing", "Species Research"]
        ),
        TriviaQuestion(
            question: "Which company was accused of monopolistic practices in online retail?",
            correctAnswer: "Amazon",
            wrongAnswers: ["eBay", "Walmart", "Alibaba"]
        ),
        TriviaQuestion(
            question: "What year did Russia invade Ukraine?",
            correctAnswer: "2022",
            wrongAnswers: ["2020", "2021", "2023"]
        ),
        TriviaQuestion(
            question: "What is the name of the controversial practice of using algorithms to determine insurance rates?",
            correctAnswer: "Algorithmic Underwriting",
            wrongAnswers: ["AI Pricing", "Smart Rate Analysis", "Digital Risk Assessment"]
        )
    ]
    
    static func getShuffledQuestions() -> [TriviaQuestion] {
        allQuestions.shuffled()
    }
}

// MARK: - Game Controller

class TriviaDuelController: ObservableObject {
    @Published var currentQuestion: TriviaQuestion
    @Published var shuffledAnswers: [String] = []
    @Published var questionNumber: Int = 0
    @Published var lives: Int = 3
    @Published var score: Int = 0
    @Published var streak: Int = 0
    @Published var selectedAnswer: String? = nil
    @Published var isAnswerRevealed: Bool = false
    @Published var isGameOver: Bool = false
    @Published var isFirstQuestion: Bool = true
    @Published var showCorrectAnimation: Bool = false
    @Published var showWrongAnimation: Bool = false
    
    private var questions: [TriviaQuestion] = []
    private var questionIndex: Int = 0
    
    var highScore: Int {
        get { UserDefaults.standard.integer(forKey: "TriviaDuelHighScore") }
        set { UserDefaults.standard.set(newValue, forKey: "TriviaDuelHighScore") }
    }
    
    init() {
        // Always start with Cookie Monster question
        currentQuestion = TriviaQuestions.cookieMonsterQuestion
        shuffledAnswers = currentQuestion.allAnswers
        questions = TriviaQuestions.getShuffledQuestions()
    }
    
    func selectAnswer(_ answer: String) {
        guard !isAnswerRevealed else { return }
        
        selectedAnswer = answer
        isAnswerRevealed = true
        HapticManager.shared.triviaSelect()
        
        let isCorrect = answer == currentQuestion.correctAnswer
        
        if isCorrect {
            // Correct answer
            showCorrectAnimation = true
            streak += 1
            score += 100 * streak // Combo scoring
            HapticManager.shared.triviaCorrect()
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                self?.showCorrectAnimation = false
                self?.nextQuestion()
            }
        } else {
            // Wrong answer
            showWrongAnimation = true
            streak = 0
            HapticManager.shared.triviaWrong()
            
            if isFirstQuestion {
                // First question wrong = immediate game over
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    self?.showWrongAnimation = false
                    self?.isGameOver = true
                }
            } else {
                // Lose a life
                lives -= 1
                
                if lives <= 0 {
                    // Game over
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                        self?.showWrongAnimation = false
                        self?.isGameOver = true
                    }
                } else {
                    // Continue to next question
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                        self?.showWrongAnimation = false
                        self?.nextQuestion()
                    }
                }
            }
        }
        
        // Update high score
        if score > highScore {
            highScore = score
        }
    }
    
    func nextQuestion() {
        isFirstQuestion = false
        questionNumber += 1
        selectedAnswer = nil
        isAnswerRevealed = false
        
        if questionIndex < questions.count {
            currentQuestion = questions[questionIndex]
            shuffledAnswers = currentQuestion.allAnswers
            questionIndex += 1
        } else {
            // Reshuffle and continue (endless mode)
            questions = TriviaQuestions.getShuffledQuestions()
            questionIndex = 0
            currentQuestion = questions[questionIndex]
            shuffledAnswers = currentQuestion.allAnswers
            questionIndex += 1
        }
    }
    
    func resetGame() {
        questions = TriviaQuestions.getShuffledQuestions()
        questionIndex = 0
        questionNumber = 0
        lives = 3
        score = 0
        streak = 0
        selectedAnswer = nil
        isAnswerRevealed = false
        isGameOver = false
        isFirstQuestion = true
        showCorrectAnimation = false
        showWrongAnimation = false
        
        // Always start with Cookie Monster question
        currentQuestion = TriviaQuestions.cookieMonsterQuestion
        shuffledAnswers = currentQuestion.allAnswers
    }
}

// MARK: - Main Game View

struct TriviaDuelGameView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @StateObject private var controller = TriviaDuelController()
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)? = nil) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
    }
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                    Color(red: 0.05, green: 0.05, blue: 0.15)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Animated background particles
            GeometryReader { geo in
                ForEach(0..<20, id: \.self) { i in
                    Circle()
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: CGFloat.random(in: 20...60))
                        .position(
                            x: CGFloat.random(in: 0...geo.size.width),
                            y: CGFloat.random(in: 0...geo.size.height)
                        )
                        .blur(radius: 10)
                }
            }
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Lives display
                livesView
                
                Spacer()
                
                // Question area
                questionView
                
                Spacer()
                
                // Answer buttons
                answersView
                
                Spacer().frame(height: 30)
            }
            
            // Correct animation overlay
            if controller.showCorrectAnimation {
                correctOverlay
            }
            
            // Wrong animation overlay
            if controller.showWrongAnimation {
                wrongOverlay
            }
            
            // Game over overlay
            if controller.isGameOver {
                gameOverOverlay
            }
        }
    }
    
    // MARK: - Header View
    
    var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            Spacer()
            
            VStack(spacing: 4) {
                Text("TRIVIA DUEL")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .yellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                            .font(.caption)
                        Text("\(controller.score)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                    
                    if controller.streak > 1 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .foregroundColor(.orange)
                                .font(.caption)
                            Text("x\(controller.streak)")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.orange)
                        }
                    }
                }
            }
            
            Spacer()
            
            // Question counter
            Text("Q\(controller.questionNumber + 1)")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
                .frame(width: 50)
        }
        .padding(.horizontal, 20)
        .padding(.top, 50)
    }
    
    // MARK: - Lives View
    
    var livesView: some View {
        HStack(spacing: 8) {
            if controller.isFirstQuestion {
                // Show warning for first question
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text("GET THIS WRONG = INSTANT LOSS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.red)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Color.red.opacity(0.2))
                        .overlay(Capsule().stroke(Color.red.opacity(0.5), lineWidth: 1))
                )
            } else {
                ForEach(0..<3, id: \.self) { index in
                    Image(systemName: index < controller.lives ? "heart.fill" : "heart")
                        .font(.system(size: 24))
                        .foregroundColor(index < controller.lives ? .red : .gray.opacity(0.4))
                }
            }
        }
        .padding(.top, 20)
    }
    
    // MARK: - Question View
    
    var questionView: some View {
        VStack(spacing: 16) {
            Text(controller.currentQuestion.question)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 24)
        }
        .padding(.horizontal, 16)
    }
    
    // MARK: - Answers View
    
    var answersView: some View {
        VStack(spacing: 12) {
            ForEach(controller.shuffledAnswers, id: \.self) { answer in
                answerButton(answer: answer)
            }
        }
        .padding(.horizontal, 20)
    }
    
    func answerButton(answer: String) -> some View {
        let isSelected = controller.selectedAnswer == answer
        let isCorrect = answer == controller.currentQuestion.correctAnswer
        let showResult = controller.isAnswerRevealed
        
        var backgroundColor: Color {
            if showResult {
                if isCorrect {
                    return Color.green
                } else if isSelected {
                    return Color.red
                }
            }
            return Color.white.opacity(isSelected ? 0.25 : 0.1)
        }
        
        var borderColor: Color {
            if showResult {
                if isCorrect {
                    return Color.green
                } else if isSelected {
                    return Color.red
                }
            }
            return Color.white.opacity(isSelected ? 0.6 : 0.2)
        }
        
        return Button(action: {
            controller.selectAnswer(answer)
        }) {
            HStack {
                Text(answer)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                if showResult && isCorrect {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.white)
                        .font(.title2)
                } else if showResult && isSelected && !isCorrect {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white)
                        .font(.title2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(borderColor, lineWidth: 2)
            )
        }
        .disabled(controller.isAnswerRevealed)
    }
    
    // MARK: - Correct Overlay
    
    var correctOverlay: some View {
        VStack {
            Text("CORRECT!")
                .font(.system(size: 48, weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.green, .mint],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            
            if controller.streak > 1 {
                Text("🔥 \(controller.streak)x STREAK!")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.orange)
            }
            
            Text("+\(100 * controller.streak) points")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.black.opacity(0.9))
        )
        .transition(.scale.combined(with: .opacity))
    }
    
    // MARK: - Wrong Overlay
    
    var wrongOverlay: some View {
        VStack(spacing: 16) {
            Text("WRONG!")
                .font(.system(size: 48, weight: .black))
                .foregroundColor(.red)
            
            Text("Correct: \(controller.currentQuestion.correctAnswer)")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            
            if controller.isFirstQuestion {
                Text("First question wrong = Game Over!")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.red.opacity(0.8))
            } else if controller.lives > 0 {
                HStack(spacing: 8) {
                    ForEach(0..<controller.lives, id: \.self) { _ in
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                    }
                    Text("remaining")
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.black.opacity(0.9))
        )
        .transition(.scale.combined(with: .opacity))
    }
    
    // MARK: - Game Over Overlay
    
    var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            VStack(spacing: 25) {
                Text("GAME OVER")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.red, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                
                VStack(spacing: 8) {
                    Text("FINAL SCORE")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.gray)
                    Text("\(controller.score)")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                
                VStack(spacing: 4) {
                    Text("Questions Answered")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.gray)
                    Text("\(controller.questionNumber)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.orange)
                }
                
                if controller.score >= controller.highScore && controller.score > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.yellow)
                        Text("NEW HIGH SCORE!")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.yellow)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.yellow.opacity(0.2))
                    )
                } else {
                    HStack(spacing: 8) {
                        Text("Best:")
                            .foregroundColor(.gray)
                        Text("\(controller.highScore)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.yellow)
                    }
                }
                
                // Show different buttons for online vs offline mode
                if onGameFinished != nil {
                    Text("Your score will be matched against another player")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                } else {
                    VStack(spacing: 12) {
                        Button(action: { controller.resetGame() }) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise")
                                Text("PLAY AGAIN")
                            }
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 200, height: 50)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [.orange, .yellow],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        }
                        
                        Button(action: { dismiss() }) {
                            Text("EXIT")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.top, 10)
                    }
                }
            }
        }
        .transition(.opacity)
        .onAppear {
            // Submit score for async matchmaking
            onGameFinished?(controller.score)
        }
    }
}

// MARK: - Online Entry Point (Async - Play First, Match Later)

struct TriviaDuelOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "trivia_duel", gameMode: gameMode) { onFinished in
            TriviaDuelGameView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

// MARK: - Preview

#Preview {
    TriviaDuelGameView(gameMode: nil)
}
