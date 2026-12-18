//
//  GameScene.swift
//  Pong
//
//  Created by Fernando Santillana on 20/10/26.
//
import SpriteKit

final class GameScene: SKScene {
    
    private let ballRadius: CGFloat = 12
    private let ballSpeed: CGFloat = 450
    private let ball = SKShapeNode()
    private let minimumVerticalSpeed: CGFloat = 120
    
    private let paddleSize = CGSize(width: 110, height: 6)
    private let playerPaddle = SKShapeNode()
    private let opponentPaddle = SKShapeNode()
    
    private let humanScoreLabel = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
    private let opponentScoreLabel = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
    private let messageLabel = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
    
    private var scoreKeeper = ScoreKeeper(pointsToWin: 7)
    
    private enum State {
        case waitingToServe
        case playing
        case gameOver
    }
    
    private var state: State = .waitingToServe
    private let serveDelay: TimeInterval = 1
    
    override func didMove(to view: SKView) {
        backgroundColor = .black
        physicsWorld.gravity = .zero
        view.showsPhysics = true
        setUpWalls()
        setUpScoreLabels()
        setUpMessageLabel()
        setUpPaddles(in: view)
        setUpBall()
        serve()
    }

    override func update(_ currentTime: TimeInterval) {
        guard state == .playing else { return }
        keepBallAtConstantSpeed()
        checkForGoal()
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if state == .gameOver {
            restartGame()
            return
        }
        movePaddle(with: touches)
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        movePaddle(with: touches)
    }
    
    private func movePaddle(with touches: Set<UITouch>) {
        guard let touch = touches.first else { return }
        let targetX = touch.location(in: self).x
        let halfWidth = paddleSize.width / 2
        playerPaddle.position.x = min(max(targetX, halfWidth), size.width - halfWidth)
    }
    
    private func keepBallAtConstantSpeed() {
        guard let body = ball.physicsBody else { return }
        var velocity = body.velocity
        
        if abs(velocity.dy) < minimumVerticalSpeed {
            velocity.dy = velocity.dy < 0 ? -minimumVerticalSpeed : minimumVerticalSpeed
        }
        
        let currentSpeed = hypot(velocity.dx, velocity.dy)
        guard currentSpeed > 0 else { return }
        
        let scale = ballSpeed / currentSpeed
        body.velocity = CGVector(dx: velocity.dx * scale, dy: velocity.dy * scale)
        
    }
    
    private func checkForGoal() {
        if ball.position.y < -ballRadius {
            goalScored(by: .opponent)
        } else if ball.position.y > size.height + ballRadius {
            goalScored(by: .human)
        }
    }
    
    private func goalScored(by scorer: Player) {
        scoreKeeper.awardPoint(to: scorer)
        updateScoreLabels()
        
        if let winner = scoreKeeper.winner {
           endGame(winner: winner)
        } else {
            serve()
        }
    }
    
    private func endGame(winner: Player) {
        state = .gameOver
        ball.physicsBody?.velocity = .zero
        ball.position = CGPoint(x: frame.midX, y: frame.midY)
        let result = (winner == .human) ? "You win!" : "You Lose"
        messageLabel.text = result + "\nTap to play again!"
    }
    
    private func restartGame() {
        scoreKeeper.reset()
        updateScoreLabels()
        messageLabel.text = ""
        serve()
    }
    
    private func addWall(from start: CGPoint, to end: CGPoint) {
        let wall = SKNode()
        let body = SKPhysicsBody(edgeFrom: start, to: end)
        body.friction = 0
        body.restitution = 1
        wall.physicsBody = body
        addChild(wall)
    }
    
    private func setUpWalls() {
        let bottomLeft = CGPoint(x: 0, y: 0)
        let bottomRight = CGPoint(x: size.width, y: 0)
        let topLeft = CGPoint(x: 0, y: size.height)
        let topRight = CGPoint(x: size.width, y: size.height)
        
        addWall(from: bottomLeft, to: topLeft)
        addWall(from: bottomRight, to: topRight)
    }
    
    private func setUpBall() {
        ball.path = CGPath(ellipseIn: CGRect(x: -ballRadius, y: -ballRadius, width: ballRadius * 2, height: ballRadius * 2), transform: nil)
        ball.fillColor = .white
        ball.strokeColor = .clear
        ball.position = CGPoint(x: frame.midX, y: frame.midY)
        
        let body = SKPhysicsBody(circleOfRadius: ballRadius)
        body.friction = 0
        body.restitution = 1
        body.linearDamping = 0
        body.angularDamping = 0
        body.allowsRotation = false
        body.usesPreciseCollisionDetection = true
        ball.physicsBody = body
        
        addChild(ball)
    }
    
    private func setUpPaddles(in view: SKView) {
        let bottomMargin = view.safeAreaInsets.bottom + 60
        let topMargin = view.safeAreaInsets.top + 60
        
        configurePaddle(playerPaddle, at: CGPoint(x: frame.midX, y: bottomMargin))
        configurePaddle(opponentPaddle, at: CGPoint(x: frame.midX, y: size.height - topMargin))
    }
    
    private func configurePaddle(_ paddle: SKShapeNode, at position: CGPoint) {
        let rect = CGRect(x: -paddleSize.width / 2, y: -paddleSize.height / 2, width: paddleSize.width, height: paddleSize.height)
        
        paddle.path = CGPath(roundedRect: rect,
                                   cornerWidth: paddleSize.height / 2,
                                   cornerHeight: paddleSize.height / 2,
                                   transform: nil)
        
        paddle.fillColor = .white   
        paddle.strokeColor = .clear
        paddle.position = position
        
        let body = SKPhysicsBody(rectangleOf: paddleSize)
        body.isDynamic = false
        body.friction = 0
        body.restitution = 1
        paddle.physicsBody = body
        
        addChild(paddle)
    }
    
    private func launchBall() {
        let spread = CGFloat.random(in: -0.5...0.5)
        let direction: CGFloat = Bool.random() ? 1 : -1
        ball.physicsBody?.velocity = CGVector(
            dx: ballSpeed * sin(spread),
            dy: ballSpeed * cos(spread) * direction
        )
        state = .playing
    }
    
    private func serve() {
        state = .waitingToServe
        ball.physicsBody?.velocity = .zero
        ball.position = CGPoint(x: frame.midX, y: frame.midY)
        
        let wait = SKAction.wait(forDuration: serveDelay)
        let launch = SKAction.run { [weak self] in
            self?.launchBall()
        }
        run(SKAction.sequence([wait, launch]))
    }
    
    private func setUpScoreLabels() {
        for label in [humanScoreLabel, opponentScoreLabel] {
            label.fontSize = 72
            label.fontColor = SKColor(white: 1, alpha: 0.25)
            label.horizontalAlignmentMode = .center
            label.verticalAlignmentMode = .center
            label.zPosition = -1
            addChild(label)
        }
        opponentScoreLabel.position = CGPoint(x: frame.midX, y: frame.midY + 80)
        humanScoreLabel.position = CGPoint(x: frame.midX, y: frame.midY - 80)
        updateScoreLabels()
    }
    
    private func updateScoreLabels() {
        humanScoreLabel.text = "\(scoreKeeper.humanScore)"
        opponentScoreLabel.text = "\(scoreKeeper.opponentScore)"
    }
    
    private func setUpMessageLabel() {
        messageLabel.fontSize = 28
        messageLabel.fontColor = .white
        messageLabel.numberOfLines = 0
        messageLabel.horizontalAlignmentMode = .center
        messageLabel.verticalAlignmentMode = .center
        messageLabel.position = CGPoint(x: frame.midX, y: frame.midY - 160)
        messageLabel.zPosition = 1
        addChild(messageLabel)
    }
}
