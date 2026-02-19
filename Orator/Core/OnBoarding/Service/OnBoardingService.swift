//
//  OnboardingService.swift
//  Braille
//
//  Created by Aditya Chauhan on 30/01/26.
//

import Foundation
import SwiftUI

class OnboardingService {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding = false
    
    func completeOnboarding() {
        hasCompletedOnboarding = true
    }
    
    func resetOnboarding() {
        hasCompletedOnboarding = false
    }
}
