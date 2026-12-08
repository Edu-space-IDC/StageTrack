#include "NativeIntroScreen.h"

namespace
{
constexpr juce::uint32 background = 0xff05030f;
constexpr juce::uint32 purple = 0xff9333ff;
constexpr juce::uint32 blue = 0xff4195ff;
constexpr juce::uint32 white = 0xfff4f1ff;

float easeOut(float value)
{
    value = juce::jlimit(0.0f, 1.0f, value);
    const auto inverse = 1.0f - value;
    return 1.0f - inverse * inverse * inverse;
}

float smooth(float value)
{
    value = juce::jlimit(0.0f, 1.0f, value);
    return value * value * (3.0f - 2.0f * value);
}

juce::Path svgPath(const char* data)
{
    return juce::Drawable::parseSVGPath(data);
}
}

NativeIntroScreen::NativeIntroScreen(std::function<void()> finishedCallback)
    : onFinished(std::move(finishedCallback)), startedAt(juce::Time::getMillisecondCounter())
{
    juce::Random random(0x5a17c0de);
    for (auto& particle : particles)
        particle = { random.nextFloat(), random.nextFloat(), 0.5f + random.nextFloat() * 1.5f,
                     0.012f + random.nextFloat() * 0.030f, random.nextFloat() * juce::MathConstants<float>::twoPi,
                     random.nextBool() };
    setOpaque(true);
    startTimerHz(30);
}

void NativeIntroScreen::timerCallback()
{
    if (juce::Time::getMillisecondCounter() - startedAt >= 5800) {
        finish();
        return;
    }
    repaint();
}

void NativeIntroScreen::finish()
{
    if (finished) return;
    finished = true;
    stopTimer();
    if (onFinished) onFinished();
}

void NativeIntroScreen::mouseDown(const juce::MouseEvent& event)
{
    if (event.position.x >= (float) getWidth() - 76.0f && event.position.y <= 76.0f) {
        soundMuted = !soundMuted;
        if (onSoundMutedChanged) onSoundMutedChanged(soundMuted);
        repaint();
        return;
    }
    finish();
}

void NativeIntroScreen::drawLogo(juce::Graphics& g, juce::Rectangle<float> bounds, float elapsed)
{
    constexpr float viewX = 290.0f, viewY = 235.0f;
    const float scale = juce::jmin(bounds.getWidth() / 755.0f, bounds.getHeight() / 770.0f);
    const float x = bounds.getCentreX() - 377.5f * scale;
    const float y = bounds.getCentreY() - 385.0f * scale;
    const auto mapPath = [=](juce::Path path, float dx, float dy, float pieceScale) {
        path.applyTransform(juce::AffineTransform::scale(scale * pieceScale)
                                .translated(x + dx - viewX * scale * pieceScale,
                                            y + dy - viewY * scale * pieceScale));
        return path;
    };

    auto purplePart = svgPath("M298 520V385C298 300 365 243 440 243C470 243 495 250 512 262L970 495C1010 518 1035 560 1035 605C1035 650 1010 690 973 712C980 690 975 665 940 637L512 413C500 408 485 408 470 412C450 420 438 440 438 465V652L355 608C318 588 298 556 298 520Z");
    auto bluePart = svgPath("M352 868C700 715 780 680 866 629C910 635 934 670 934 705C934 745 905 775 870 792L402 995C350 1010 308 975 308 932C308 905 325 880 352 868Z");
    auto playPart = svgPath("M515 515C515 495 535 485 552 495L732 592C748 602 748 622 732 632L552 733C535 740 515 730 515 712Z");

    const float purpleIn = easeOut((elapsed - 0.45f) / 0.85f);
    const float blueIn = easeOut((elapsed - 0.78f) / 0.85f);
    const float playIn = easeOut((elapsed - 1.42f) / 0.62f);
    if (purpleIn > 0.0f) {
        auto part = mapPath(purplePart, (1.0f - purpleIn) * -48.0f, (1.0f - purpleIn) * -46.0f, 0.72f + 0.28f * purpleIn);
        g.setOpacity(purpleIn);
        g.setGradientFill(juce::ColourGradient(juce::Colour(purple), bounds.getX(), bounds.getY(),
                                                juce::Colour(0xff7628ef), bounds.getRight(), bounds.getBottom(), false));
        g.fillPath(part);
    }
    if (blueIn > 0.0f) {
        auto part = mapPath(bluePart, (1.0f - blueIn) * 50.0f, (1.0f - blueIn) * 44.0f, 0.72f + 0.28f * blueIn);
        g.setOpacity(blueIn);
        g.setGradientFill(juce::ColourGradient(juce::Colour(0xff56b2ff), bounds.getX(), bounds.getBottom(),
                                                juce::Colour(blue), bounds.getRight(), bounds.getY(), false));
        g.fillPath(part);
    }
    if (playIn > 0.0f) {
        auto part = mapPath(playPart, 0.0f, 0.0f, 0.55f + playIn * 0.45f);
        g.setOpacity(playIn);
        g.setColour(juce::Colour(white));
        g.fillPath(part);
    }
    g.setOpacity(1.0f);

    const float ringProgress = smooth((elapsed - 1.75f) / 1.35f);
    if (ringProgress < 1.0f && elapsed > 1.75f) {
        const float ringSize = scale * (150.0f + 520.0f * ringProgress);
        const auto center = juce::Point<float>(x + 0.48f * bounds.getWidth(), y + 0.49f * bounds.getHeight());
        g.setColour(juce::Colour(blue).withAlpha((1.0f - ringProgress) * 0.65f));
        g.drawEllipse(center.x - ringSize * 0.5f, center.y - ringSize * 0.5f, ringSize, ringSize, 1.4f * scale);
        const float secondProgress = smooth((elapsed - 2.0f) / 1.35f);
        if (secondProgress < 1.0f && elapsed > 2.0f) {
            const float secondSize = scale * (150.0f + 520.0f * secondProgress);
            g.setColour(juce::Colour(purple).withAlpha((1.0f - secondProgress) * 0.55f));
            g.drawEllipse(center.x - secondSize * 0.5f, center.y - secondSize * 0.5f,
                          secondSize, secondSize, 1.4f * scale);
        }
    }

    if (playIn > 0.98f && elapsed > 2.05f && elapsed < 3.45f) {
        const float sweep = (elapsed - 2.05f) / 1.4f;
        juce::Graphics::ScopedSaveState state(g);
        g.reduceClipRegion(bounds.toNearestInt());
        const float lineX = bounds.getX() - bounds.getWidth() + sweep * bounds.getWidth() * 3.0f;
        juce::Path streak;
        streak.addQuadrilateral(lineX, bounds.getY(), lineX + 13.0f * scale, bounds.getY(),
                                lineX - 100.0f * scale, bounds.getBottom(), lineX - 113.0f * scale, bounds.getBottom());
        g.setColour(juce::Colours::white.withAlpha(0.12f * std::sin(sweep * juce::MathConstants<float>::pi)));
        g.fillPath(streak);
    }
}

void NativeIntroScreen::paint(juce::Graphics& g)
{
    const float elapsed = (juce::Time::getMillisecondCounter() - startedAt) / 1000.0f;
    const auto area = getLocalBounds().toFloat();
    const float centerX = area.getCentreX(), centerY = area.getCentreY() - 40.0f;
    const float minSide = juce::jmin(area.getWidth(), area.getHeight());
    g.fillAll(juce::Colour(background));

    const float glowSize = minSide * 0.72f;
    g.setGradientFill(juce::ColourGradient(juce::Colour(0x493f27a8), centerX, centerY,
                                           juce::Colour(0x0005030f), centerX + glowSize * 0.5f, centerY, true));
    g.fillEllipse(centerX - glowSize * 0.5f, centerY - glowSize * 0.5f, glowSize, glowSize);

    const float beamFade = easeOut(elapsed / 0.85f);
    for (int side = 0; side < 2; ++side) {
        juce::Path beam;
        beam.startNewSubPath(centerX - 5.0f, 0.0f);
        beam.lineTo(centerX + 5.0f, 0.0f);
        beam.lineTo(area.getWidth(), area.getHeight());
        beam.lineTo(0.0f, area.getHeight());
        beam.closeSubPath();
        const float angle = (side == 0 ? -1.0f : 1.0f) * (0.24f + 0.98f * (1.0f - easeOut(elapsed / 5.0f)));
        beam.applyTransform(juce::AffineTransform::rotation(angle, centerX, 0.0f));
        const auto colour = side == 0 ? juce::Colour(purple) : juce::Colour(blue);
        g.setOpacity(beamFade * (0.105f + 0.07f * std::sin(elapsed + (float) side)));
        g.setGradientFill(juce::ColourGradient(colour, centerX, 0.0f, colour.withAlpha(0.0f), centerX, area.getHeight(), false));
        g.fillPath(beam);
    }
    g.setOpacity(1.0f);

    juce::Random random(0x3517);
    for (auto& particle : particles) {
        particle.y -= particle.speed / 30.0f;
        particle.phase += 0.018f;
        if (particle.y < 0.0f) { particle.y = 1.0f; particle.x = random.nextFloat(); }
        const float alpha = 0.15f + 0.24f * std::abs(std::sin(particle.phase + elapsed));
        const auto colour = particle.purple ? juce::Colour(purple) : juce::Colour(blue);
        g.setColour(colour.withAlpha(alpha));
        const float diameter = particle.radius * (0.72f + minSide / 900.0f);
        g.fillEllipse(particle.x * area.getWidth(), particle.y * area.getHeight(), diameter, diameter);
    }

    const float logoSize = juce::jmin(minSide * 0.37f, 290.0f);
    const float groupHeight = logoSize + 130.0f;
    const float groupTop = area.getCentreY() - groupHeight * 0.5f - 12.0f;
    juce::Rectangle<float> logoBounds(centerX - logoSize * 0.5f, groupTop, logoSize, logoSize);
    g.setGradientFill(juce::ColourGradient(juce::Colour(0x303c5fd5), logoBounds.getCentreX(), logoBounds.getCentreY(),
                                           juce::Colour(0x003c5fd5), logoBounds.getRight(), logoBounds.getBottom(), true));
    g.fillEllipse(logoBounds.expanded(logoSize * 0.22f));

    const float floatOffset = elapsed > 3.0f ? std::sin((elapsed - 3.0f) * 1.57f) * 5.0f : 0.0f;
    drawLogo(g, logoBounds.translated(0.0f, floatOffset), elapsed);

    const juce::String word = "StageCue";
    const float fontSize = juce::jlimit(34.0f, 72.0f, area.getWidth() * 0.08f);
    const juce::Font font(juce::FontOptions(fontSize, juce::Font::bold));
    const float titleY = logoBounds.getBottom() + 19.0f;
    const float titleWidth = juce::GlyphArrangement::getStringWidth(font, word);
    float letterX = centerX - titleWidth * 0.5f;
    for (int i = 0; i < word.length(); ++i) {
        const float progress = easeOut((elapsed - (2.28f + i * 0.07f)) / 0.62f);
        const juce::String character = juce::String::charToString(word[i]);
        const auto characterWidth = juce::GlyphArrangement::getStringWidth(font, character);
        if (progress > 0.0f) {
            const auto colour = i < 5 ? juce::Colour(white) : juce::Colour(purple).interpolatedWith(juce::Colour(blue), (i - 5) / 2.0f);
            g.setColour(colour.withAlpha(progress));
            g.setFont(font);
            g.drawText(character, juce::Rectangle<float>(letterX, titleY + (1.0f - progress) * 30.0f,
                                                         characterWidth + 2.0f, fontSize * 1.35f).toNearestInt(),
                       juce::Justification::centred, false);
        }
        letterX += characterWidth;
    }

    const float barProgress = easeOut((elapsed - 3.45f) / 1.65f);
    if (barProgress > 0.0f) {
        const auto bar = juce::Rectangle<float>(centerX - juce::jmin(320.0f, area.getWidth() * 0.46f) * 0.5f,
                                                titleY + fontSize * 1.38f,
                                                juce::jmin(320.0f, area.getWidth() * 0.46f), 3.0f);
        g.setColour(juce::Colour(0x18ffffff));
        g.fillRoundedRectangle(bar, 1.5f);
        auto fill = bar.withWidth(bar.getWidth() * barProgress);
        g.setGradientFill(juce::ColourGradient(juce::Colour(purple), fill.getX(), fill.getY(),
                                                juce::Colour(blue), fill.getRight(), fill.getY(), false));
        g.fillRoundedRectangle(fill, 1.5f);
    }

    const auto buttonArea = juce::Rectangle<float>(area.getRight() - 58.0f, 16.0f, 42.0f, 42.0f);
    g.setColour(juce::Colour(0x16ffffff));
    g.fillEllipse(buttonArea);
    g.setColour(juce::Colour(white).withAlpha(0.82f));
    const float iconX = buttonArea.getCentreX() - 8.0f, iconY = buttonArea.getCentreY() - 8.0f;
    juce::Path speaker;
    speaker.startNewSubPath(iconX, iconY + 5.0f); speaker.lineTo(iconX + 5.0f, iconY + 5.0f);
    speaker.lineTo(iconX + 12.0f, iconY); speaker.lineTo(iconX + 12.0f, iconY + 16.0f);
    speaker.lineTo(iconX + 5.0f, iconY + 11.0f); speaker.lineTo(iconX, iconY + 11.0f); speaker.closeSubPath();
    g.fillPath(speaker);
    if (soundMuted) g.drawLine(iconX + 15.0f, iconY + 3.0f, iconX + 22.0f, iconY + 13.0f, 1.8f);
    else {
        juce::Path wave; wave.startNewSubPath(iconX + 15.0f, iconY + 4.0f);
        wave.quadraticTo(iconX + 21.0f, iconY + 8.0f, iconX + 15.0f, iconY + 12.0f);
        g.strokePath(wave, juce::PathStrokeType(1.5f));
    }
}
