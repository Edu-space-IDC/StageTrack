#pragma once
#include <JuceHeader.h>
#include <array>
#include <functional>

class NativeIntroScreen final : public juce::Component, private juce::Timer
{
public:
    explicit NativeIntroScreen(std::function<void()> finished);
    void paint(juce::Graphics&) override;
    void mouseDown(const juce::MouseEvent&) override;

    std::function<void(bool)> onSoundMutedChanged;

private:
    struct Particle { float x, y, radius, speed, phase; bool purple; };
    void timerCallback() override;
    void drawLogo(juce::Graphics&, juce::Rectangle<float>, float);
    void finish();

    std::function<void()> onFinished;
    std::array<Particle, 90> particles {};
    juce::uint32 startedAt = 0;
    bool soundMuted = false;
    bool finished = false;
    JUCE_DECLARE_NON_COPYABLE_WITH_LEAK_DETECTOR(NativeIntroScreen)
};
